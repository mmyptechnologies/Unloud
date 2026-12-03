# Unloud — project memory for Claude Code

> Copy this file to the root of the Flutter repo. Claude Code reads it at the start of every session.

## What we are building
**Unloud: Less Phone, More Life** — a minimal screen-time control app for Android (iOS later).
Users pick the apps that make their day "loud" (Instagram, YouTube, …). Unloud then:
- shows a **noise ring** that turns jagged as they scroll and smooths out when they rest,
- **blocks** those apps during **quiet hours** and after **daily limits** run out, with a calm pause screen,
- runs **Go quiet** focus sessions (all loud apps blocked; optional strict mode),
- shows a weekly chart and a shareable **daily receipt**,
- is paid: hard paywall after onboarding, 3-day free trial on the yearly plan.

Feature parity target: the iOS app "brainrot: screen time control" — same jobs, completely different look (ours is minimal, monochrome, no mascot).

## Stack (do not change without asking)
- **Flutter** (stable channel, Dart 3), Android first. `minSdk 26`, `targetSdk` = latest required by Google Play.
- **Kotlin** native module for the blocking engine (UsageStats + foreground service + overlay-capable shield activity). See `docs/04-android-blocking-engine.md`.
- **State:** `flutter_riverpod`. **Routing:** `go_router`.
- **Backend:** Firebase — Auth (anonymous, upgradeable to Google), Firestore, Cloud Functions (TypeScript, Node 20+), Analytics, Crashlytics.
- **Payments:** Google Play Billing (`in_app_purchase` + `in_app_purchase_android`) **and Razorpay** (`razorpay_flutter`) as the alternative billing system. INR for India, USD for the rest of the world. Read `docs/05-payments-razorpay-inr-usd.md` before touching anything payment-related.

## Where things are
- Product spec: `docs/01-product-spec.md`
- Design system + screen notes: `docs/02-design-system.md`, tokens in `design/tokens.json`
- Screen references: `design/screens/png/*.png` (look at these) and `design/screens/html/*.html` (exact spacing, colours, copy)
- Architecture, folders, data model, platform channel: `docs/03-architecture.md`
- Blocking engine: `docs/04-android-blocking-engine.md`
- Payments: `docs/05-payments-razorpay-inr-usd.md`
- Play Store launch & policy: `docs/06-play-store-launch.md`
- Milestone prompts: `docs/07-claude-code-prompts.md`
- Starter code to adapt (not copy blindly): `reference-code/`
- Brand assets: `assets/` (fonts, logo SVG/PNG, Android adaptive icon layers, store graphics)

## Non-negotiable rules
1. **Match the designs.** Use the PNGs + static HTML as the source of truth for layout, copy and colour. Use tokens from `lib/core/theme/` only — no hard-coded hex values or font sizes in widgets.
2. **Quiet mode = dark.** The blocked-app pause and focus screens use the dark palette. Everything else is light.
3. **Usage data never leaves the phone.** App usage, app lists and rules stay on device (SharedPreferences/native). Firestore stores only account + entitlement + payment records. Do not add analytics events that include app names.
4. **Never trust the client for entitlement.** Pro status is written only by Cloud Functions after verifying Google Play or Razorpay. Firestore rules forbid client writes to `users/{uid}.pro`.
5. **Payments follow Google Play policy.** Google Play Billing is always available. Razorpay is offered only where enabled in `functions/src/pricing.ts` (`RAZORPAY_COUNTRIES`) *and* through Google's user-choice / alternative billing APIs, and every Razorpay transaction is reported to Google with the External Transactions API. Never ship a build that offers Razorpay without that flow.
6. **Play policy for the blocker.** No `QUERY_ALL_PACKAGES` (use a launcher `<queries>` intent). No AccessibilityService in v1. Show the in-app disclosure screen before each special permission. Foreground service type `specialUse` with a clear description.
7. **Secrets** (Razorpay key secret, webhook secret, Play service account) live only in Cloud Functions secrets. The app only ever sees the Razorpay **key id**.
8. **No new dependencies** beyond `docs/03-architecture.md` without asking me first.
9. **Accessibility:** every tappable element ≥ 44×44, semantic labels on icon buttons, text contrast ≥ 4.5:1 (tokens already pass).
10. Prices are config, not code: `functions/src/pricing.ts` (Razorpay) and Play Console (Play Billing). The paywall shows prices fetched at runtime.

## Working style
- Before a milestone: read the docs it names, then show me a short plan (files to add/change) and wait for "go".
- Small commits per feature, message format `feat(today): noise ring painter`.
- After changes run: `dart format .`, `flutter analyze` (zero warnings), `flutter test`. For functions: `npm run lint && npm run build && npm test` in `functions/`.
- When an Android or Play API is involved, check the current official docs before coding (APIs and policies change). If something in these docs is out of date, tell me and propose the fix.
- Ask before: changing the stack, adding permissions, changing prices, touching Firestore rules, or anything that would need a new Play Console declaration.

## Commands
```bash
flutter pub get
flutter run                         # debug on device (blocking needs a real device)
flutter test
dart run flutter_launcher_icons     # regenerate launcher icons from assets/android
cd functions && npm i && npm run build
firebase emulators:start --only functions,firestore,auth
firebase deploy --only functions,firestore:rules
```

## Glossary
- **Loud apps** – the apps the user picked. Only these are measured and blocked.
- **Noise** – 0–100 score (shown as "dB") from recent loud-app time with a 2-hour half-life. Levels: Silent 0–20, Calm 21–40, Murmur 41–60, Loud 61–80, Deafening 81–100.
- **Quiet hours** – scheduled windows when loud apps are blocked.
- **Daily limit** – minutes per loud app per day; after that the app is blocked until midnight.
- **Go quiet** – a focus session; all loud apps blocked until the timer ends.
- **Strict mode** – no unlocks during quiet hours or focus.
- **Unlock** – a temporary open (5/10/15/30 min) from the pause screen; max 3 per day.
- **Quiet day** – a day where total loud time stayed within the sum of daily limits. Consecutive quiet days = streak.
