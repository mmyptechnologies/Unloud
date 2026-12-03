# 07 — Milestone prompts for Claude Code

Paste one prompt at a time. Wait for Claude Code to show its plan, reply "go", review the diff, test on a real Android phone, commit, then move on. Each milestone should end with a working app.

---

### M0 — Project setup
```
Read CLAUDE.md and docs/03-architecture.md.
Create the Flutter project "unloud" with application id app.unloud (Android only for now, minSdk 26).
Copy the kit's assets/ folder into the project, register the Geist fonts from docs/02-design-system.md,
set up flutter_launcher_icons and flutter_native_splash exactly as documented and generate them.
Add the allowed dependencies, flutter_lints, the folder structure from 03-architecture.md, go_router with placeholder
routes for every screen, Riverpod, and l10n with an English ARB file.
Set up Firebase (I will run `flutterfire configure` myself — tell me when).
Done when: app launches showing the dark splash, then a placeholder Welcome screen; flutter analyze is clean.
```

### M1 — Design system + all screens with fake data
```
Read docs/02-design-system.md, design/tokens.json and look at every PNG in design/screens/png
(open the matching HTML in design/screens/html for exact sizes and copy).
1. Port reference-code/flutter/lib/core/theme/unloud_theme.dart into lib/core/theme and build every component
   in the components table under lib/core/ui with a widget test each.
2. Port reference-code/flutter/lib/features/today/ (noise_score.dart, noise_ring.dart) with unit tests for the
   noise formula in docs/01-product-spec.md.
3. Build screens 01–07 pixel-close to the PNGs using fake data providers, plus the undrawn screens listed in
   01-product-spec.md in the same style. Light screens on paper, pause + focus screens dark.
4. Add a debug-only "Design gallery" route that lists all screens.
Done when: each screen matches its PNG side by side at 390x844 (show me screenshots), no overflow at 360dp and at
text scale 1.3.
```

### M2 — Native blocking engine
```
Read docs/04-android-blocking-engine.md and reference-code/android/.
Implement in Kotlin under android/app/src/main/kotlin/app/unloud/blocker: RuleStore, UsageRepo, RuleEngine
(pure, with JVM unit tests for every branch incl. quiet hours across midnight), UsageMonitorService (specialUse
foreground service), ShieldActivity using a cached "shield" FlutterEngine created in UnloudApp, BootReceiver.
Manifest exactly as in the doc — no QUERY_ALL_PACKAGES, no AccessibilityService.
Implement the BlockerChannel methods from docs/03-architecture.md and a Dart wrapper in
lib/core/platform/blocker_channel.dart.
Done when: with rules saved through a debug screen, opening Instagram after its limit shows the pause screen
within ~1 second on my phone; Close returns home; Hold-to-open 5m lets me in and re-blocks after 5 minutes.
```

### M3 — Onboarding + permissions
```
Build the onboarding flow from docs/01-product-spec.md: Welcome, the three prominent-disclosure screens
(copy in docs/06-play-store-launch.md), Pick loud apps (screen 01) with real data from launchableApps,
default rules created on finish, router gates. Re-check permissions on resume. Denied permission = explain
and continue, never loop.
Add the "Keep Unloud running" screen with OEM-specific autostart help (Xiaomi, Realme/Oppo, Vivo, Samsung,
OnePlus).
Done when: a fresh install goes Welcome → permissions → pick apps → (paywall placeholder) → Today with my real apps.
```

### M4 — Today, Rules, Focus, Pause (real data)
```
Wire Today (screen 03) to todayStats, noise score and limits; refresh on resume + every 60s.
Wire Rules (screen 06): quiet hours CRUD with edit screen, limits edit, strict mode; save through saveRules.
Wire Go quiet setup + running screen (05) with startFocus/endFocus, notification countdown, strict behaviour.
Wire the pause screen (04) in shieldMain: reason-specific copy, breathing circle, unlock chips, hold-to-open,
unlocks left, strict mode handling.
Done when: all flows in docs/01-product-spec.md work on device, including strict mode and the 3-unlocks limit.
```

### M5 — Insights + shareable receipt
```
Build Insights (07): week/month chart from dailyTotals + daily rollups, deltas, today's receipt.
Share receipt: render a 1080x1350 PNG (paper bg, receipt, unloud lockup from assets/logo/svg at the bottom)
and open the share sheet via share_plus. Log receipt_shared.
Done when: shared image looks like the design and contains no app icons, only names.
```

### M6 — Firebase: auth, Firestore, rules
```
Anonymous auth on first launch, optional "Sign in with Google" in Settings (link credential).
Create users/{uid} on first launch. Write firestore.rules exactly as in docs/05 and tests with the emulator.
Settings screen: account, restore purchases, manage/cancel subscription, privacy policy, terms, support email,
delete account (callable function that deletes user data + auth user).
Add Crashlytics + the analytics events from docs/01 (no app names in params).
```

### M7 — Google Play Billing
```
Read docs/05-payments-razorpay-inr-usd.md.
Implement the paywall (02) with in_app_purchase: load unloud_pro yearly/monthly + trial-3d offer, show prices
from ProductDetails, purchase, restore. Cloud Functions: verifyPlayPurchase (subscriptionsv2 + acknowledge) and
playRtdn (Pub/Sub). Entitlement only from the server. Free mode when not Pro (measure only, blocking off).
Port reference-code/functions/src/pricing.ts, entitlements.ts and playBilling.ts. Unit tests.
Done when: a license tester can subscribe with the trial, entitlement flips to Pro, cancel in Play → Pro ends at
period end.
```

### M8 — Razorpay via user choice billing (India INR, US USD)
```
Read docs/05 again, especially the reporting section.
Client: billing router — Play country from BillingConfig; if country is in RAZORPAY_COUNTRIES enable user choice
billing; on alternative choice call createRazorpaySubscription with the externalTransactionToken, open
razorpay_flutter with the subscription_id, then verifyRazorpayPayment; wait for the entitlement stream.
If in_app_purchase_android lacks the needed API, write BillingChoiceBridge.kt as described.
Server: port reference-code/functions/src/razorpay.ts and playReporting.ts: createRazorpaySubscription,
verifyRazorpayPayment, razorpayWebhook (signature check on raw body, idempotent), cancelRazorpaySubscription,
reporting of initial/trial/renewal/refund transactions to the External Transactions API, hourly retry job.
Unit tests for signatures, plan selection by country, entitlement mapping and report payloads.
Done when (test mode): India tester sees Google's choice screen, picks Unloud, pays ₹5 auth via UPI/card,
gets the trial; webhook flips Pro; a zero-amount transaction appears in the reporting log; a US tester gets USD
plans; a tester in a non-enrolled country only sees Google Play.
```

### M9 — Polish & release
```
Go through docs/06-play-store-launch.md. Accessibility pass (TalkBack labels, 44dp targets, contrast),
reduced motion, Hinglish-ready strings, battery check (<2%/day), ProGuard/R8 rules for Razorpay and Flutter,
app signing, versioning, privacy policy + terms pages (simple static site), store screenshots at 1080x2340
with captions, release build on internal track.
```

---

## Tips for working with Claude Code on this project
- Start each session with: "Read CLAUDE.md. We are on milestone Mx."
- If it drifts from the design, paste the PNG path and say: "Match this exactly."
- Blocking must be tested on a real phone (`flutter run` with USB debugging); emulators don't behave like Xiaomi/Realme phones.
- Keep a `docs/decisions.md` where Claude Code logs any deviation from these docs.
