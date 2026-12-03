# 03 — Architecture

## Repo layout
```
unloud/
├─ CLAUDE.md
├─ pubspec.yaml
├─ assets/            fonts/, android/, logo/ (copied from this kit)
├─ lib/
│  ├─ main.dart                 # Firebase init, ProviderScope, router
│  ├─ shield_main.dart          # 2nd Dart entrypoint for the pause screen (cached engine)
│  ├─ app/router.dart           # go_router routes + redirect (onboarding / paywall gates)
│  ├─ core/
│  │  ├─ theme/                 # unloud_theme.dart (from reference-code), tokens
│  │  ├─ ui/                    # shared widgets from 02-design-system.md
│  │  ├─ platform/blocker_channel.dart   # MethodChannel wrapper (API below)
│  │  ├─ format.dart            # 1h 12m, 42m, dates
│  │  └─ analytics.dart
│  ├─ features/
│  │  ├─ onboarding/            # welcome, permission explainers, pick apps
│  │  ├─ today/                 # noise_score.dart, noise_ring.dart, today_screen.dart
│  │  ├─ rules/                 # quiet hours, limits, strict
│  │  ├─ shield/                # pause screen (runs in shield engine)
│  │  ├─ focus/                 # setup + running
│  │  ├─ insights/              # chart, receipt, share image
│  │  ├─ paywall/               # paywall UI + billing_router.dart
│  │  └─ settings/
│  └─ l10n/                     # ARB files (en; hi-Latn later)
├─ android/app/src/main/kotlin/app/unloud/
│  ├─ MainActivity.kt
│  ├─ UnloudApp.kt              # Application: pre-warms + caches the shield FlutterEngine
│  ├─ blocker/                  # UsageMonitorService, RuleEngine, RuleStore, UsageRepo, ShieldActivity, BootReceiver
│  ├─ billing/                  # (only if in_app_purchase_android lacks a needed API) BillingChoiceBridge.kt
│  └─ channel/BlockerChannel.kt
├─ functions/                   # Firebase Cloud Functions (TypeScript)
│  └─ src/ index.ts, pricing.ts, razorpay.ts, playBilling.ts, playReporting.ts, entitlements.ts
├─ firestore.rules
└─ test/
```
Application id: **`app.unloud`** (change before first upload if you own another domain — it can never change after publishing).

## Dependencies (allowed list)
App: `flutter_riverpod`, `go_router`, `firebase_core`, `firebase_auth`, `google_sign_in`, `cloud_firestore`, `cloud_functions`, `firebase_analytics`, `firebase_crashlytics`, `in_app_purchase`, `in_app_purchase_android`, `razorpay_flutter`, `share_plus`, `path_provider`, `intl`, `flutter_localizations`, `shared_preferences`, `url_launcher`, `package_info_plus`.
Dev: `flutter_lints`, `flutter_launcher_icons`, `flutter_native_splash`, `mocktail`.
Functions: `firebase-functions`, `firebase-admin`, `razorpay`, `googleapis`, `zod`; dev `typescript`, `eslint`, `vitest`.
Use the latest stable versions; check pub.dev / npm before pinning.

## Where data lives
| Data | Store | Why |
|---|---|---|
| Loud apps, quiet-hours rules, limits, strict flag, focus state, unlock counters | Native `SharedPreferences` file `unloud_rules` (JSON), written through the channel | The Kotlin service must read it without Flutter running |
| Usage history | Not stored — always read from `UsageStatsManager` (keeps ~7–10 days on most devices). For month view, keep a tiny daily rollup in `unloud_daily` prefs: `{date: {loudMin, pickups, blockedOpens}}` written at day end by the service | Privacy + simplicity |
| Account, entitlement, payment records | Firestore | Server-verified |

### Firestore model
```
users/{uid}
  createdAt, country, locale, trialUsed: bool
  pro: { active, source: "play"|"razorpay", plan: "yearly"|"monthly",
         currency: "INR"|"USD", status, trialEndsAt, currentPeriodEnd,
         playPurchaseToken?, razorpaySubscriptionId?, updatedAt }        # server-only
payments/{razorpaySubscriptionId}   # server-only
  uid, plan, currency, amountMinor, status, externalTransactionToken,
  initialExternalTransactionId, reportedToGoogle: [{id, at, amountMicros}], createdAt
webhookEvents/{eventId}             # idempotency, server-only
```
`firestore.rules`: users can read `users/{uid}` when `request.auth.uid == uid`; clients may write only `country`, `locale`; everything else denied. `payments`, `webhookEvents`: no client access.

## Platform channel `app.unloud/blocker` (Dart ⇄ Kotlin)
| Method | Args | Returns |
|---|---|---|
| `permissions` | – | `{usageAccess, overlay, notifications, batteryUnrestricted}` |
| `openSettings` | `{which: usage|overlay|notifications|battery|appDetails}` | – |
| `launchableApps` | `{withUsageDays: 7}` | `[{package, label, avgMinutesPerDay, iconPng?}]` sorted by usage |
| `saveRules` | full rules JSON (schema below) | – |
| `startMonitor` / `stopMonitor` | – | – |
| `todayStats` | – | `{loudMinutes, pickups, perApp: [{package, minutes}], intervals: [{package, startMs, endMs}], blockedOpens}` |
| `dailyTotals` | `{days: 7|30}` | `[{date, loudMinutes}]` |
| `grantUnlock` | `{package, minutes}` | `{ok, unlocksLeft}` |
| `startFocus` | `{minutes, strict, label}` | – |
| `endFocus` | `{force: bool}` | `{ok}` (refused while strict) |
| `focusState` | – | `{running, endsAtMs, strict, label}` |
| `goHome` | – | – (used by pause screen "Close") |
| `shieldContext` (shield engine only) | – | `{package, label, reason, usedMin, limitMin, untilMs, unlocksLeft, strict}` |

Events (EventChannel `app.unloud/blocker/events`): `focusTick`, `focusEnded`, `rulesChanged`.

### Rules JSON
```json
{
  "loudApps": ["com.instagram.android", "com.google.android.youtube"],
  "limits": {"com.instagram.android": 45, "com.google.android.youtube": 30},
  "quietHours": [
    {"id":"bed","name":"Bedtime","start":"23:00","end":"07:00","days":[1,2,3,4,5,6,7],"enabled":true,"apps":"all"}
  ],
  "strict": true,
  "maxUnlocksPerDay": 3,
  "pro": true
}
```
`pro: false` → the service measures but never blocks (free mode). The app sets `pro` from the Firestore entitlement.

## State management
Riverpod providers: `entitlementProvider` (Firestore stream), `rulesProvider` (Notifier, persists via channel), `todayStatsProvider` (polls every 60 s while Today visible), `noiseProvider` (derived), `permissionsProvider`, `billingRouterProvider`.

## Router gates
```
/welcome → /onboarding/... → /paywall → /today
redirect: if !onboardingDone → /welcome; if onboardingDone && !permissions.usageAccess → /onboarding/usage
Pro-only routes (/rules/edit, /focus) redirect to /paywall?source=... when !pro
```

## Two Flutter engines
- Main app engine (normal).
- **Shield engine**: created in `UnloudApp.onCreate`, entrypoint `shieldMain`, cached as `"shield"`. `ShieldActivity : FlutterActivity` uses `withCachedEngine("shield")` so the pause screen appears in ~100 ms. The shield Dart code must not initialise heavy services; it only calls `shieldContext`, `grantUnlock`, `goHome`.
