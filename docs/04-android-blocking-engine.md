# 04 — Android blocking engine (Kotlin)

The hard part of the app. Build it first as a plain Kotlin module with unit tests for the rule engine, then wire the channel.

## Approach (v1): UsageStats + foreground service + shield activity
No AccessibilityService in v1. Google Play only allows it with in-app prominent disclosure, a declaration and a review video, and apps that are not accessibility tools get extra scrutiny; developers of similar blockers report getting approved after replacing it with UsageStats-based detection at the cost of a few hundred ms of latency. Website blocking (which does need Accessibility or a VPN) is therefore v2.

```
UsageMonitorService (foreground, type specialUse)
 ├─ while screen is ON: every 600 ms → UsageRepo.currentForeground()  (queryEvents ACTIVITY_RESUMED)
 ├─ RuleEngine.decide(package, now, RuleStore.snapshot(), UsageRepo.todayMinutes(pkg))
 ├─ if Block → ShieldLauncher.show(package, reason)   (debounced: don't relaunch while shield is on top)
 ├─ limit warnings (5 min left) and focus countdown notification
 └─ day rollover → write daily rollup, reset unlock counters
```

## Permissions & manifest
```xml
<uses-permission android:name="android.permission.PACKAGE_USAGE_STATS" tools:ignore="ProtectedPermissions"/>
<uses-permission android:name="android.permission.SYSTEM_ALERT_WINDOW"/>
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_SPECIAL_USE"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
<uses-permission android:name="android.permission.VIBRATE"/>

<!-- See launchable apps without QUERY_ALL_PACKAGES -->
<queries>
  <intent>
    <action android:name="android.intent.action.MAIN"/>
    <category android:name="android.intent.category.LAUNCHER"/>
  </intent>
</queries>

<service android:name=".blocker.UsageMonitorService"
    android:exported="false"
    android:foregroundServiceType="specialUse">
  <property android:name="android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE"
      android:value="Blocks the apps the user selected during the times the user selected (digital wellbeing / self-control)."/>
</service>

<activity android:name=".blocker.ShieldActivity"
    android:exported="false"
    android:excludeFromRecents="true"
    android:launchMode="singleInstance"
    android:taskAffinity="app.unloud.shield"
    android:theme="@style/ShieldTheme"
    android:screenOrientation="portrait"/>

<receiver android:name=".blocker.BootReceiver" android:exported="false">
  <intent-filter><action android:name="android.intent.action.BOOT_COMPLETED"/></intent-filter>
</receiver>
```
Do **not** add `QUERY_ALL_PACKAGES`, `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`, `BIND_ACCESSIBILITY_SERVICE` or `BIND_DEVICE_ADMIN`.

### Granting
| Permission | Check | Settings intent |
|---|---|---|
| Usage access | `AppOpsManager.unsafeCheckOpNoThrow(OPSTR_GET_USAGE_STATS, uid, pkg) == MODE_ALLOWED` | `Settings.ACTION_USAGE_ACCESS_SETTINGS` (+ `package:` data URI where supported) |
| Display over apps | `Settings.canDrawOverlays(ctx)` | `Settings.ACTION_MANAGE_OVERLAY_PERMISSION` with `package:` URI |
| Notifications | `NotificationManagerCompat.areNotificationsEnabled()` | runtime request (API 33+) |
| Battery | `PowerManager.isIgnoringBatteryOptimizations(pkg)` | `Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS` (list screen, no special permission) |

Each grant is preceded by a Flutter disclosure screen (see product spec). Re-check on `onResume`.

## Foreground detection
- `UsageStatsManager.queryEvents(lastQueryMs - 2000, now)`; walk events; keep the latest `ACTIVITY_RESUMED` package (API 29+; `MOVE_TO_FOREGROUND` below 29). Track `lastQueryMs`.
- Poll only while the screen is interactive (`ACTION_SCREEN_ON/OFF`, `ACTION_USER_PRESENT` receiver registered in the service). Screen off → stop the loop.
- Ignore: our own package, the default launcher (`PackageManager.resolveActivity(HOME intent)`), `com.android.systemui`, dialer/emergency apps, Settings.

## Today's usage
- From local midnight, pair `ACTIVITY_RESUMED` → next `ACTIVITY_PAUSED`/`ACTIVITY_STOPPED` per package; add the open interval up to now for the current app. Cache totals and only process new events each tick.
- Pickups = count of `KEYGUARD_HIDDEN` events today (API 28+).
- `intervals` for the noise score: merge adjacent intervals of loud apps (gap < 30 s).
- `launchableApps` average = total foreground minutes over the last 7 days ÷ 7 (`queryAndAggregateUsageStats` is fine here).

## Rule engine (pure Kotlin, unit-tested)
`fun decide(pkg, now, rules, usedMin, unlocks, focus): Decision` — order in `01-product-spec.md`:
not loud → Allow · unlock active → Allow · focus running → Block(FOCUS, until=focus.end) · inside quiet hours → Block(QUIET_HOURS, until=window end) · used ≥ limit → Block(LIMIT, until=midnight) · Allow.
Quiet-hours windows may cross midnight (23:00–07:00 counts for the start day's weekday until 07:00 next day). Weekdays 1=Mon…7=Sun. Test DST-free (IST) and DST zones.
If `rules.pro == false` → always Allow (free mode only measures).

## Showing the shield
- `ShieldActivity : FlutterActivity`, `provideFlutterEngine` returns the cached `"shield"` engine created in `UnloudApp.onCreate()` with `DartExecutor.DartEntrypoint(FlutterInjector.instance().flutterLoader().findAppBundlePath(), "shieldMain")`.
- Launch from the service with `FLAG_ACTIVITY_NEW_TASK | FLAG_ACTIVITY_CLEAR_TOP | FLAG_ACTIVITY_NO_ANIMATION`, extras `package`, `reason`, `untilMs`.
- Background activity starts are restricted on Android 10+; holding the **Display over other apps** permission is the documented exemption that makes this work. **Verify against the current behaviour-changes pages for the targetSdk you build with, and test on Android 13, 14, 15 and 16 devices.** If a launch is blocked, fall back to a full-screen `TYPE_APPLICATION_OVERLAY` native view (same copy, simplified) with Close and Open buttons.
- Back button on the shield = Close (go home). Never leave the user on a blank screen.
- `goHome`: `startActivity(Intent(ACTION_MAIN).addCategory(CATEGORY_HOME).addFlags(FLAG_ACTIVITY_NEW_TASK))` then `finish()`.
- After `grantUnlock`, finish the shield; the user lands back in the app. When the unlock expires while the app is still in front, show the shield again.

## Focus sessions
- Stored in RuleStore: `focus = {endsAtMs, strict, label}`.
- Ongoing notification with countdown: `setUsesChronometer(true)`, `setChronometerCountDown(true)`, `setWhen(endsAtMs)`.
- `endFocus(force=false)` refused when strict. End → notification "You were quiet for N minutes." + event to Flutter.

## Unlock budget
- `unlocks: {pkg: untilMs}`, `unlockCount: {yyyy-MM-dd: n}`; `maxUnlocksPerDay` default 3. Strict mode → 0 during quiet hours and focus.

## Survival (critical in India: Xiaomi/Redmi, Realme, Oppo, Vivo, OnePlus, Samsung)
- `START_STICKY`, restart from `BootReceiver` and on app open; heartbeat check from the app (`permissions` + "service running").
- Settings → "Keep Unloud running" screen: battery-unrestricted button + OEM-specific autostart instructions (detect `Build.MANUFACTURER`; open the OEM autostart activity when it exists, otherwise show text steps). Show it once after onboarding and whenever the heartbeat finds the service dead.
- Since Android 15, BOOT_COMPLETED may not start some foreground-service types — check that `specialUse` is still allowed for your targetSdk; if not, start the service the next time the user unlocks the phone or opens the app.

## Battery budget
Target < 2 % per day. Poll only with screen on; reuse the `UsageEvents` object; no wake locks; no network in the service.

## Tests
- JVM unit tests for `RuleEngine` (all branches, midnight crossing, strict, unlock expiry) and for the usage interval pairing.
- Manual matrix: Pixel (stock), Samsung One UI, Xiaomi HyperOS, Realme/Oppo ColorOS, on Android 13–16.

## iOS (later, not v1)
Needs Apple's Screen Time APIs (FamilyControls, ManagedSettings, DeviceActivity), the Family Controls entitlement approved by Apple for distribution, a Mac with Xcode and a separate shield extension. Keep Dart code platform-agnostic behind `BlockerChannel` so an iOS implementation can be added.
