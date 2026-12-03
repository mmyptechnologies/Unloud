# 06 — Google Play launch checklist

## Store listing
- **App name (≤30):** `Unloud: Less Phone, More Life` (29)
- **Short description (≤80):** `Block reels and scrolling apps, set quiet hours and daily limits. Stay calm.`
- **Full description:** lead with the problem in the user's words, then: noise ring · quiet hours · daily limits · pause screen · Go quiet focus · daily receipt. Mention plainly: uses Usage Access and Display over other apps to block the apps you choose; usage data stays on your phone. No health claims (don't say it cures brain fog, anxiety or addiction).
- **Graphics:** icon `assets/store/play-store-icon-512.png`; feature graphic `assets/store/feature-graphic-1024x500.png`; phone screenshots — export real app screens at 1080×2340 (start from `design/screens/png` layouts; add a one-line caption band above each in Geist 500).
- Category: Productivity (or Health & Fitness — test both with store listing experiments). Contact email + privacy policy URL required.

## Policy declarations (Play Console → App content)
| Item | What to declare |
|---|---|
| Foreground service | `specialUse` — "Monitors which app is in front so it can block the apps the user chose during the times the user chose." Provide a short screen recording. |
| Usage access / app activity | Data safety: "App activity → Other actions / Installed apps": collected? **No** if nothing leaves the device. Processed on device only. |
| Display over other apps | Explain it's used to show the pause screen over blocked apps. |
| Data safety | Account info (email if Google sign-in), purchase history (subscriptions) — collected, not shared, encrypted in transit, deletion on request. |
| Payments | Enroll in the alternative billing programs before shipping a build with Razorpay (see 05). |
| Target audience | 18+ (keeps it simple; payments + no child features). |
| Ads | No ads. |
| Account deletion | In-app Settings → Delete account + a web URL describing the process (required when the app has accounts). |

## Prominent disclosure (in-app, before each special permission)
Full screen, shown during normal onboarding, separate from other text:
> **Unloud needs Usage Access**
> To block the apps you picked, Unloud checks which app is open and how long you've used it today. This information stays on your phone and is never uploaded.
> [Continue to settings] [Not now]

Same pattern for Display over other apps ("…to show the pause screen on top of a blocked app.").

## Release steps
1. Internal testing track → test with 5–10 Indian devices (Xiaomi, Realme, Samsung, Vivo).
2. Closed testing (new personal developer accounts must run a closed test with testers for 14 days before production — check current requirement for your account type).
3. Production staged rollout 10 % → 50 % → 100 %.
4. Pre-launch report clean; Android vitals: ANR < 0.47 %, crash < 1.09 %.

## Before every release
- `flutter analyze` clean, tests green, version bumped.
- Payment flows tested end-to-end in test mode (Play + Razorpay INR + Razorpay USD).
- External transaction reporting verified for at least one test transaction.
