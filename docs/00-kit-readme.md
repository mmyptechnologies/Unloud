# Unloud — Claude Code build kit

Everything Claude Code needs to build **Unloud: Less Phone, More Life** (Android, Flutter + Kotlin, Firebase, Google Play Billing + Razorpay with INR in India and USD elsewhere).

## Start here
1. Install: Flutter (stable), Android Studio + SDK, a real Android phone with USB debugging, Node 22, Firebase CLI, Claude Code.
2. Create accounts: Google Play Console, Firebase project, Razorpay (complete KYC, enable Subscriptions, request International payments).
3. Make an empty folder `unloud/`, copy **this whole kit** into it (keep the folder names), and move `CLAUDE.md` to the root.
4. Open Claude Code in that folder and paste the **M0** prompt from `docs/07-claude-code-prompts.md`. Continue milestone by milestone (M0 → M9).
5. Fill the placeholders listed below as you go.

## What's inside
```
CLAUDE.md                         project memory — Claude Code reads this every session
docs/
  01-product-spec.md              features, flows, copy, noise formula, blocking rules
  02-design-system.md             tokens, fonts, components, icon + splash setup
  03-architecture.md              folders, packages, data model, platform channel API
  04-android-blocking-engine.md   Kotlin engine: UsageStats, foreground service, shield, Play policy
  05-payments-razorpay-inr-usd.md Google Play rules, Razorpay subscriptions, INR/USD, reporting to Google
  06-play-store-launch.md         listing text, declarations, disclosure copy, release steps
  07-claude-code-prompts.md       copy-paste prompts M0–M9
design/
  tokens.json                     colours, type, spacing, radii
  screens/png/                    8 screens at 2x (look at these)
  screens/html/                   same screens as static HTML (exact CSS + copy)
  screens/all-screens-overview.png
  canvas-source/                  editable design-canvas source files
assets/
  fonts/                          Geist + Geist Mono TTF (SIL Open Font License)
  logo/svg, logo/png              icon (light/dark), mark, wordmark (outlined), lockups
  android/                        adaptive icon layers, legacy icon, notification icon, splash mark
  store/                          Play icon 512, feature graphic 1024x500
reference-code/
  flutter/                        theme, noise score (+ checks), noise ring painter
  functions/                      Cloud Functions in TypeScript: pricing, Razorpay, Play Billing, reporting (+ tests)
  android/                        rule engine (+ tests), monitor service, shield activity
  firestore.rules
```
Verified before shipping this kit: the Cloud Functions type-check and their unit tests pass; the Kotlin rule engine compiles and passes its checks. The Flutter files and the Android service/activity skeletons were not compiled here — Claude Code builds and tests them on a device in M1/M2.

## Payments in one paragraph
Google Play requires its own billing for in-app subscriptions, except in countries with an alternative-billing program. So: **Google Play Billing is always there**; **Razorpay** is offered next to it in **India (INR, incl. UPI AutoPay)** and, once enrolled, in the **US and other program countries (USD)**; everyone else pays through Google Play at a USD-based price. Every Razorpay sale must be reported to Google (India: within 24 hours) and Google still charges a reduced fee. Full details: `docs/05`.

## Placeholders to fill
| What | Where |
|---|---|
| Application id (`app.unloud`) — permanent after first upload | `docs/03`, Android `build.gradle` |
| Prices (₹499/₹99, $19.99/$4.99 suggested) | Play Console + `functions/src/pricing.ts` |
| Razorpay plan ids (test + live, 4 plans) | `functions/src/pricing.ts` |
| Razorpay key id / secrets, webhook secret | Functions params & secrets |
| Countries enrolled for alternative billing | `RAZORPAY_COUNTRIES` in `pricing.ts` |
| GST/tax rate | `TAX_INCLUSIVE_RATE` (ask your CA) |
| Support email, privacy policy & terms URLs, website (`unloud.app` is a placeholder) | Settings screen, Play listing |

## Design canvas
The live, editable design is on Claude: https://claude.ai/artifact/GLwqaBaaYDLtFydhFD3ctG
