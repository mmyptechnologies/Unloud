# Decisions log

Deviations from the kit docs, and choices the docs left open.

## M0 (2026-12-03)
- **Flutter 3.50.1 / Dart 3.14.** Since Flutter 3.47, Material lives in the `material_ui` package and
  `package:flutter/material.dart` is deprecated. New code imports `package:material_ui/material_ui.dart`;
  the reference code under `reference-code/` still uses the old import and is adapted as each file is ported.
  `GlobalMaterialLocalizations` now comes from `material_ui`; `GlobalWidgetsLocalizations` still from
  `flutter_localizations`. Cupertino localizations are not registered (Android only).
- `material_ui` is a new dependency that is not on the allowed list in docs/03. It is the Flutter-team
  package that `flutter create` now adds, and it replaces an import rather than adding a capability.
- **minSdk 26** set explicitly in `android/app/build.gradle.kts`; targetSdk follows Flutter's default.
- **Adaptive icon inset 0%.** `flutter_launcher_icons` adds a 16% inset by default; the kit's foreground art
  already keeps the glyph in the 66dp safe zone, so the extra inset would shrink it.
- **Firebase not initialised yet.** Packages are installed, but `Firebase.initializeApp` waits for
  `flutterfire configure` (run by the owner) to generate `lib/firebase_options.dart` and `google-services.json`.
- **Onboarding flag is in memory** (`onboardingDoneProvider`) until M3 persists it.
- **Bottom nav** is a stock `NavigationBar` placeholder; M1 replaces it with the custom `BottomNav`.
- The kit's `reference-code/` is kept in the repo for later milestones and excluded from `flutter analyze`.

## M1 (2026-12-03)
- **Started without a separate plan sign-off.** The owner asked to see the real screens in the APK, so the M1
  plan went straight into the PR description for review.
- **Icons are hand-drawn `CustomPainter`s** (`lib/core/ui/u_icon.dart`) ported from the design's SVG paths,
  so no icon package was added.
- **Fake data** lives in `lib/data/fake_data.dart` behind Riverpod providers in `lib/data/providers.dart`;
  M2/M7 swap the providers' sources without touching screens. Rule edits and focus sessions work in memory.
- **"Left today"** is computed (sum of limits − loud time), so with the design's fake limits (45+30+15) it
  shows 18m where the drawing shows 48m.
- **Pick apps** scrolls the list and pins the footer, so a phone with many apps still shows Continue.
- **Focus screen with strict mode** shows a disabled "Hold to end early" plus the lock line, as drawn;
  the spec's "lock line instead" was read as "lock line explains why it is disabled".
- **Blocked websites row** is behind `websiteBlocking = false` (v2).
- **Design gallery** (`/debug/gallery`) and pause-screen previews exist only in debug builds; reachable from
  the Welcome screen and Settings.

## M2 (Android blocking engine)
- Kotlin engine logic is pure (RuleEngine, UsageMath, RulesJson, RuleStore over a `KeyValue` interface) so it runs as JVM unit tests: `cd android && ./gradlew :app:testDebugUnitTest` (also in CI).
- Debug-only "Blocker test bench" (`/debug/blocker`, linked from Settings in debug builds) to try real blocking before M3 wires onboarding and Rules to the engine. Its strings are English and not in the ARB on purpose: it never ships.
- The shield engine reads `shieldContext` each time ShieldActivity resumes; Close calls `goHome`, Hold-to-open calls `grantUnlock` (the native side finishes the shield when the unlock is granted).
- Rules JSON: quiet-hours `apps` is always `"all"` until per-window app lists get a UI.

## iOS (side by side with Android)
- iOS project added (`app.unloud`, iOS 16+, deployment target 16.0; plugins come in through Swift Package Manager, so there is no Podfile). Blocking uses Apple Screen Time: FamilyControls authorization, Apple's FamilyActivityPicker (Unloud gets opaque tokens, never app names) and ManagedSettingsStore shields. Code: `ios/Runner/BlockerPlugin.swift`, same channel name as Android.
- Today on iOS: Screen Time access, pick apps, focus sessions shield the picked apps. Next: a DeviceActivityMonitor extension for quiet hours and daily limits, and a ShieldConfiguration extension for the Unloud pause look.
- Shipping needs the Family Controls (Distribution) entitlement, which the account holder requests from Apple for the app id. Debug builds work on a device with a development profile.
- CI compiles iOS with `flutter build ios --debug --no-codesign` on macOS.

## M3 + M4 wiring (real data)
- `deviceDataProvider` is true only in `main()`. Tests, the gallery's screenshots and widget tests run on fake data by default; `test/device_flow_test.dart` runs the real-data paths against a mocked native channel.
- Rules, onboarding state and app names are saved in SharedPreferences on the phone (`lib/data/device.dart` keys) and every rules change is sent to the engine with `saveRules`. Nothing goes to Firebase.
- Until billing (M7), `proProvider` is true so the engine blocks for everyone. M7 replaces it with the server-verified entitlement.
- Quiet-day streak counts days since onboarding finished (`installed_on`), so days before setup don't inflate it.
- Phone-brand help on Keep Unloud running uses `Build.MANUFACTURER` and tries the known autostart screens (`Autostart.kt`), falling back to the app's settings page.
- iPhone: onboarding is Screen Time access, then Apple's picker; overlay, notifications and Keep running are skipped. Today has no usage numbers on iPhone yet (needs a DeviceActivityReport extension).

## M5 (shareable receipt)
- The share image is `ReceiptShareCard` (360 × 450 logical) rendered off screen at 3× to a 1080 × 1350 PNG, then shared with share_plus. It uses the PNG lockup (`assets/logo/png/unloud-lockup-1200.png`) because rendering the SVG would need a new dependency.
- `Analytics.log` is a stub until Firebase (M6); `receipt_shared` carries no parameters, so no app names leave the phone.

## Blocking fix: overlay fallback + Blocking check
- Some phones (Xiaomi/HyperOS, Oppo/Realme, Vivo) have their own "pop-up windows while in background" switch that silently stops `ShieldActivity` from opening, even with the overlay permission. If the activity hasn't shown 0.9 s after a block, `ShieldOverlay` puts the same Flutter pause screen (cached shield engine) in a `TYPE_APPLICATION_OVERLAY` window. It is removed on Close, unlock, or when another app comes to the front. Back = go home.
- The native side tells the shield engine to reload (`app.unloud/shield` → `refresh`) every time it shows, so the right app and reason appear in both modes.
- Settings › Blocking check (all builds) shows permissions, whether the engine runs, the last app it saw and how the last pause screen was shown.

### Blocking fix 2: keep the engine running
- Saving rules now starts the engine natively (any new loud app or quiet-hours edit reaches a running engine).
- MainActivity starts the engine on resume and on pause (the last moment Android allows a foreground-service start).
- Today restarts a stopped engine and, if it stays off, shows "Blocking stopped" linking to Blocking check.

### Blocking fix 3: pause screen closes when the block ends
- Black screen after Go quiet: the pause screen (activity or overlay) stayed up with nothing to show.
- The engine now re-checks the app behind the pause screen every tick and closes it once nothing blocks it (Go quiet ended, quiet hours over, unlock). Ending Go quiet closes it at once.
- The pause screen closes itself if it is reopened with no block; the overlay fallback is only used when the activity never started.
