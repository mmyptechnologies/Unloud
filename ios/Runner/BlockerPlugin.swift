// iOS side of MethodChannel "app.unloud/blocker", built on Apple's Screen
// Time APIs (FamilyControls + ManagedSettings). iOS does not let apps see
// which app is open or draw over other apps, so instead of the Android
// monitor this asks for Screen Time access, lets the person pick apps with
// Apple's own picker (Unloud only gets opaque tokens, never app names), and
// shields those apps through ManagedSettingsStore.
//
// Not here yet (next step, needs app extensions and the Family Controls
// distribution entitlement from Apple): quiet-hours schedules and daily
// limits through a DeviceActivityMonitor extension, and the custom pause
// screen through a ShieldConfiguration extension.
import FamilyControls
import Flutter
import ManagedSettings
import SwiftUI
import UIKit

final class BlockerPlugin: NSObject, FlutterPlugin {
  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "app.unloud/blocker", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(BlockerPlugin(), channel: channel)
  }

  private let store = ManagedSettingsStore(named: ManagedSettingsStore.Name("unloud"))
  private let defaults = UserDefaults.standard

  private enum Key {
    static let selection = "unloud.selection"
    static let rules = "unloud.rules"
    static let focusEnds = "unloud.focus.endsAt"
    static let focusStrict = "unloud.focus.strict"
    static let focusLabel = "unloud.focus.label"
    static let focusMinutes = "unloud.focus.minutes"
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "permissions":
      let ok = AuthorizationCenter.shared.authorizationStatus == .approved
      // Same keys as Android so the Dart side stays one shape.
      result([
        "usageAccess": ok, "overlay": ok, "notifications": true,
        "batteryUnrestricted": true, "serviceRunning": isShielding,
        "screenTime": ok,
      ])
    case "requestAuthorization":
      Task { @MainActor in
        do {
          try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
          result(AuthorizationCenter.shared.authorizationStatus == .approved)
        } catch {
          result(false)
        }
      }
    case "pickApps":
      presentPicker(result: result)
    case "pickedCount":
      result(pickedCount(selection))
    case "saveRules":
      // Kept for the DeviceActivity extension (quiet hours, limits).
      defaults.set(args["json"] as? String, forKey: Key.rules)
      result(nil)
    case "rules":
      result(defaults.string(forKey: Key.rules))
    case "startMonitor", "stopMonitor":
      result(nil)  // iOS enforces shields itself; nothing to run.
    case "startFocus":
      let minutes = args["minutes"] as? Int ?? 25
      defaults.set(Date().addingTimeInterval(Double(minutes) * 60), forKey: Key.focusEnds)
      defaults.set(args["strict"] as? Bool ?? false, forKey: Key.focusStrict)
      defaults.set(args["label"] as? String ?? "", forKey: Key.focusLabel)
      defaults.set(minutes, forKey: Key.focusMinutes)
      applyShield()
      result(nil)
    case "endFocus":
      let force = args["force"] as? Bool ?? false
      if focusRunning && defaults.bool(forKey: Key.focusStrict) && !force {
        result(["ok": false])
      } else {
        clearFocus()
        result(["ok": true])
      }
    case "focusState":
      if !focusRunning { clearFocus() }
      let ends = defaults.object(forKey: Key.focusEnds) as? Date
      result([
        "running": focusRunning,
        "endsAtMs": Int64((ends?.timeIntervalSince1970 ?? 0) * 1000),
        "strict": defaults.bool(forKey: Key.focusStrict),
        "label": defaults.string(forKey: Key.focusLabel) ?? "",
        "minutes": defaults.integer(forKey: Key.focusMinutes),
      ])
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // MARK: Selection

  private var selection: FamilyActivitySelection {
    get {
      guard let data = defaults.data(forKey: Key.selection),
        let s = try? PropertyListDecoder().decode(FamilyActivitySelection.self, from: data)
      else { return FamilyActivitySelection() }
      return s
    }
    set {
      defaults.set(try? PropertyListEncoder().encode(newValue), forKey: Key.selection)
    }
  }

  private func pickedCount(_ s: FamilyActivitySelection) -> [String: Int] {
    [
      "apps": s.applicationTokens.count,
      "categories": s.categoryTokens.count,
      "websites": s.webDomainTokens.count,
    ]
  }

  private func presentPicker(result: @escaping FlutterResult) {
    guard let top = Self.topViewController() else {
      result(FlutterError(code: "blocker", message: "No view controller", details: nil))
      return
    }
    var host: UIViewController?
    let view = PickerSheet(selection: selection) { [weak self] picked in
      host?.dismiss(animated: true)
      guard let self else { return }
      if let picked {
        self.selection = picked
        if self.focusRunning { self.applyShield() }
      }
      result(self.pickedCount(self.selection))
    }
    host = UIHostingController(rootView: view)
    top.present(host!, animated: true)
  }

  private static func topViewController() -> UIViewController? {
    let scene = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .first { $0.activationState == .foregroundActive }
    var vc = scene?.windows.first { $0.isKeyWindow }?.rootViewController
    while let presented = vc?.presentedViewController { vc = presented }
    return vc
  }

  // MARK: Shield

  private var focusRunning: Bool {
    guard let ends = defaults.object(forKey: Key.focusEnds) as? Date else { return false }
    return ends > Date()
  }

  private var isShielding: Bool {
    !(store.shield.applications ?? []).isEmpty
  }

  private func applyShield() {
    let s = selection
    store.shield.applications = s.applicationTokens.isEmpty ? nil : s.applicationTokens
    store.shield.applicationCategories =
      s.categoryTokens.isEmpty ? nil : .specific(s.categoryTokens)
    store.shield.webDomains = s.webDomainTokens.isEmpty ? nil : s.webDomainTokens
  }

  private func clearFocus() {
    store.clearAllSettings()
    defaults.removeObject(forKey: Key.focusEnds)
  }
}

private struct PickerSheet: View {
  @State var selection: FamilyActivitySelection
  let onDone: (FamilyActivitySelection?) -> Void

  var body: some View {
    NavigationView {
      FamilyActivityPicker(selection: $selection)
        .navigationTitle("Loud apps")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .cancellationAction) {
            Button("Cancel") { onDone(nil) }
          }
          ToolbarItem(placement: .confirmationAction) {
            Button("Done") { onDone(selection) }
          }
        }
    }
  }
}
