# 01 — Product spec

## One line
Unloud makes your phone quieter: pick the apps that steal your day, and Unloud measures them, limits them, and blocks them when you asked it to — with a calm, minimal UI.

## Who it's for
- 16–35, India first (Hinglish-speaking Instagram/YouTube heavy users), then global English-speaking users.
- They already know they scroll too much and have tried to cut back with willpower and failed. They want a system, not a lecture.
- Tone: calm, short, never shaming. "Scroll and it gets noisy. Rest and it settles."

## Feature map (parity with brainrot, our own take)
| brainrot (iOS) | Unloud | v1? |
|---|---|---|
| Brain avatar that decays while you doomscroll | **Noise ring** that gets jagged with recent loud-app use and smooths as you rest | ✅ |
| Block apps + websites | Block apps | ✅ apps · ⏳ websites in v2 |
| Smart schedules (bedtime, mornings, meetings) | **Quiet hours** (multiple rules, days of week) | ✅ |
| Daily time allowances | **Daily limits** per app | ✅ |
| Intervention walls, unlock for 5/10/15/30 min | **Pause screen**: one breath, then Close or Hold-to-open 5/10/15/30 min, 3 unlocks/day | ✅ |
| Challenges to unlock | Hold-to-open with breathing ring (3 s) | ✅ |
| Focus timer (deep work, Pomodoro) | **Go quiet** session (25/50/90 min presets, strict option) | ✅ |
| Screen Time Receipt | **Daily receipt** card, shareable image | ✅ |
| Insights | Week chart + deltas | ✅ |
| Streaks + unlockable themes | **Quiet days** streak; themes later | ✅ streak · ⏳ themes |
| Subscription | Hard paywall, yearly with 3-day trial + monthly | ✅ |

## Screens (see `design/screens/png`)
| # | File | Purpose |
|---|---|---|
| 0 | `00-logo` | Brand reference (not an app screen) |
| 1 | `01-onboarding-pick-apps` | Pick loud apps with real 7-day average usage |
| 2 | `02-paywall` | Plans, trial, CTA |
| 3 | `03-today-noise-ring` | Home: noise ring, today's stats, loud apps vs limits, Go quiet |
| 4 | `04-blocked-app-pause` | Shown over a blocked app |
| 5 | `05-go-quiet-focus` | Running focus session |
| 6 | `06-quiet-rules` | Quiet hours, daily limits, strict mode, (websites v2) |
| 7 | `07-insights-receipt` | Week chart, delta, today's receipt, share |

Screens not drawn but required (build them in the same style; no new visual ideas):
- **Welcome** (logo, "Less phone, more life.", Get started).
- **Permission explainers** — one screen per permission: Usage access, Display over other apps, Notifications. Each is a full-screen disclosure (title, 2–3 plain sentences on what and why, "data stays on your phone", primary button "Continue to settings", secondary "Not now"). Required by Play policy.
- **Edit quiet hours rule** (name, start/end time pickers, day chips, apps: all loud apps by default).
- **Edit daily limit** (minutes stepper 5–240, step 5).
- **Go quiet setup** (preset chips 25/50/90/custom, strict toggle, Start).
- **Settings/You** (account, restore purchases, manage subscription, privacy, support, delete account). Reached from a gear icon on Today top-right (keep nav at 3 tabs).
- **Billing info screen** for India user-choice billing (Google provides one; see payments doc).

## Onboarding flow
1. Welcome → 2. Usage access explainer → system settings → back (detect grant on resume) → 3. **Pick loud apps** (screen 1): list launchable apps sorted by 7-day average usage, pre-select the top 3 social/video apps, show "N apps · Xh Ym a day" in loud colour → 4. Display-over-apps explainer → settings → 5. Notifications permission (Android 13+) → 6. **Paywall** (screen 2) → 7. Today.
- Progress dots show 3 steps: permissions, apps, plan.
- If the user denies a permission: keep them in the app, show what won't work, allow continuing. Never loop or nag (Play policy).

## Today (screen 3)
- Header: date in mono caps ("THU · 3 DEC"), streak pill ("12 quiet days", calm dot). Gear icon for settings.
- Noise ring: see formula below. Number + "dB" + level word. Ring stroke ink; turns loud orange above 60.
- Caption: "Scroll and it gets noisy. Rest and it settles."
- Stats row: LOUD TIME (today, loud apps only), PICKUPS (unlocks of the phone today — `KEYGUARD_HIDDEN`/screen-on events from UsageStats), LEFT TODAY (sum of limits − loud time, calm colour, "0m" in loud colour when exhausted).
- Loud apps today: each loud app with a limit: name, `used / limit` mono, 4 px bar; ≥ 90 % → loud colour.
- Primary button **Go quiet** → focus setup.
- Refresh on resume and every 60 s while visible.

## Noise score (implement exactly; unit-test it)
```
budgetMin   = sum of daily limits of loud apps (if none set: 60)
weighted    = Σ over loud-app foreground intervals today of ∫ 0.5^(ageHours(t) / 2) dt   (in minutes)
              (2-hour half-life; closed form per interval in reference-code/.../noise_score.dart)
noise       = clamp(round(100 × weighted / budgetMin), 0, 100)
# Example: limits 45+30+15 = 90; 72 loud minutes today, mostly hours ago → weighted ≈ 30 → noise 33 "Calm".
# 90 straight minutes of scrolling just now → weighted ≈ 70 → noise 78 "Loud".
level       = 0–20 Silent · 21–40 Calm · 41–60 Murmur · 61–80 Loud · 81–100 Deafening
```
- Ring geometry (from the design): radius R = 88 in a 220 box; amplitude A = noise/100 × 15;
  `r(t) = R + A × (0.6 sin 7t + 0.35 sin(13t + 1.3) + 0.25 sin(23t + 0.7))`, 180 segments, stroke 1.8, hairline reference circle at R.
- Optional life: when noise > 40 animate a slow phase drift (add `φ` to each sine, φ advancing 0.2 rad/s). Respect reduced-motion.

## Blocking rules (decision order, first match wins)
1. App is not a loud app → allow.
2. Temporary unlock for this app active → allow until it expires.
3. Focus session running → block (reason `focus`).
4. Inside an enabled quiet-hours window for this app → block (`quiet_hours`).
5. Today's usage ≥ daily limit → block (`limit`).
6. Otherwise allow.

## Pause screen (screen 4)
- Dark. App circle + name + reason label (DAILY LIMIT / QUIET HOURS / GOING QUIET).
- Title per reason: limit "Instagram is quiet for today." · quiet hours "Instagram is quiet until 7:00 AM." · focus "You're going quiet. 24 min left."
- Body: limit "You've used 45 of 45 minutes. It opens again at midnight."
- Breathing circle: 4 s in / 4 s out, label alternates "Breathe in" / "Breathe out".
- **Close Instagram** (primary, paper) → sends user to the home screen (`Intent.ACTION_MAIN` + `CATEGORY_HOME`).
- "Open anyway for" chips 5m/10m/15m/30m + **Hold to open for N min** (3 s hold, ring fills). Then grant a temporary unlock and return to the app.
- "2 of 3 unlocks left today". At 0, or when strict mode applies, hide the unlock section and show "Strict mode is on" / "No unlocks left today".

## Go quiet (screen 5)
- Setup: presets 25/50/90 + custom (5–180), strict toggle. Label = "Deep work" default; user can rename.
- Running: mono countdown, progress ring, silenced apps avatars, "Hold to end early" (3 s hold; disabled when strict, show lock line instead), notification with remaining time.
- On finish: haptic + notification "You were quiet for 50 minutes." → Today.

## Rules (screen 6)
- Quiet hours list with switches; tap row → edit; "+" → new rule. Defaults created at onboarding: Bedtime 23:00–07:00 daily (on), Mornings 07:00–09:00 Mon–Sat (on), Work 10:00–13:00 Mon–Fri (off).
- Daily limits list; tap → edit. Default 45 min for Instagram, 30 for YouTube, 15 for others.
- Protection: Strict mode switch. Blocked websites row is **hidden in v1** (feature flag `websiteBlocking`).

## Insights (screen 7)
- Week / Month segmented. Week = last 7 days incl. today; bars for loud time per day, today in ink, others switchOff grey.
- Total + delta vs previous period (calm colour if lower, loud if higher).
- Today's receipt: top loud apps (max 3) with minutes, "Opens blocked" count, dashed rule, LOUD TIME total.
- **Share receipt** renders the receipt card to a 1080×1350 PNG (paper background, logo lockup at the bottom, "unloud.app" placeholder URL) and opens the share sheet. This is our main viral loop — keep it beautiful.

## Paywall (screen 2)
- Shows after onboarding and whenever a free user taps a Pro feature. Close (X) leads to a limited free mode: noise ring + stats only; blocking, rules and focus are Pro.
- Plans: Yearly (default, 3-day free trial, shows per-month equivalent) and Monthly. Prices come from the payment layer at runtime in the user's currency (₹ in India, $ elsewhere). Never hard-code.
- CTA: "Start 3-day free trial" (yearly, trial eligible) / "Continue".
- Fine print: "Free for 3 days, then {price}/year. Cancel anytime." + where to cancel (Google Play or the Unloud settings screen for Razorpay).
- Links: Restore, Terms, Privacy.

## Notifications
- Foreground service notification (required): "Unloud is keeping things quiet" (low importance, no sound).
- 10 minutes before a limit runs out: "Instagram: 5 minutes left today."
- Focus finished. Trial ends tomorrow (Razorpay path; Google sends its own for Play).

## Copy rules
- Sentence case. No exclamation marks except celebrations. No shaming words ("addict", "waste").
- Numbers in GeistMono. Minutes as `42m`, hours `1h 12m`.
- Hinglish variants are a v1.1 localization task (`intl` ARB files from day one).

## Analytics (Firebase, no app names in params)
`onboarding_step`, `permission_result`, `loud_apps_selected{count}`, `paywall_view{source}`, `plan_selected{plan,currency}`, `billing_choice{system}`, `purchase_success{system,plan,currency}`, `block_shown{reason}`, `unlock_used{minutes}`, `focus_started{minutes,strict}`, `focus_completed`, `receipt_shared`.
