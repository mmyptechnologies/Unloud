# 02 — Design system

Source of truth: `design/tokens.json` (values), `design/screens/png/*.png` (look), `design/screens/html/*.html` (exact CSS: every padding, gap, size and colour is inline). The original editable canvas lives in `design/canvas-source/*.dc.html` and on the Claude design canvas.

Design reference size: **390 × 844** logical px. Lay out with flexible widgets; check 360 dp and 412 dp widths and large font scale (1.3×) without overflow.

## Look in one sentence
Paper-white and ink, one typeface family (Geist + Geist Mono), hairlines instead of cards, green only for "calm", orange only for "loud", and dark screens whenever the phone is in quiet mode.

## Fonts
Bundle `assets/fonts/*.ttf` (SIL OFL, licence in `assets/fonts/OFL.txt`). Declare in `pubspec.yaml`:
```yaml
flutter:
  fonts:
    - family: Geist
      fonts:
        - { asset: assets/fonts/Geist-Light.ttf, weight: 300 }
        - { asset: assets/fonts/Geist-Regular.ttf, weight: 400 }
        - { asset: assets/fonts/Geist-Medium.ttf, weight: 500 }
        - { asset: assets/fonts/Geist-SemiBold.ttf, weight: 600 }
    - family: GeistMono
      fonts:
        - { asset: assets/fonts/GeistMono-Light.ttf, weight: 300 }
        - { asset: assets/fonts/GeistMono-Regular.ttf, weight: 400 }
        - { asset: assets/fonts/GeistMono-Medium.ttf, weight: 500 }
```
Letter-spacing in tokens is in **em**; in Flutter `letterSpacing = em × fontSize`.

## Colour usage
| Token | Hex | Where |
|---|---|---|
| paper | #F4F4F1 | light background |
| surface | #FFFFFF | selected plan, receipt card, selected segment |
| ink | #151515 | text, primary buttons, dark background |
| muted | #6A6A66 | secondary text on paper |
| hairline | #DEDED8 | dividers, outlines |
| calm | #2F6B55 | streak dot, toggles on, "left today", positive deltas |
| loud | #C2410C | ≥90 % of limit, noise > 60, totals in onboarding |
| dark.* | see tokens | pause + focus screens |

## Components (build these first, in `lib/core/ui/`)
| Widget | Spec |
|---|---|
| `PrimaryButton` | h 56 (52 compact), radius full, ink bg / paper text; on dark: paper bg / ink text. Text 16/500. |
| `SecondaryButton` | h 52, radius full, 1 px hairline (dark: dark.line), transparent. |
| `HoldButton` | SecondaryButton that fills left→right over 3 s while pressed; releases early = cancel; haptic on complete. Semantics: "Hold for 3 seconds to …". |
| `ChipToggle` | h 44, radius full, mono 14; selected = filled (ink on light / paper on dark). |
| `AppCircle` | 36 (28/32 variants) circle, chip colour, first letter 15/500. Use real app icons only if the user turns on "Show app icons" (v1.1); default letters. |
| `SelectRow` | h 60 list row with circle, name 16/500, usage mono 12 muted, round check (24, ink filled with paper tick / 1.5 px radioOff ring). |
| `SwitchRow` | title 15/500 + mono sub 12, custom switch 44×26 (calm on / switchOff off), knob 20 white. Use `Semantics(toggled:)`. |
| `ValueRow` | h 44, title 15, mono value 13, chevron 16 muted. |
| `SectionLabel` | mono 11, +0.08em, uppercase, muted, 8 px above its list; list starts with a top hairline. |
| `StatTile` | value 20/500 (−0.02em) + label mono 11 caps. Three in a grid with hairline top & bottom. |
| `UsageBar` | name 15 + mono `used / limit` 12, 4 px track (track colour), fill ink or loud at ≥ 90 %. |
| `NoiseRing` | CustomPainter, see `reference-code/flutter/lib/features/today/noise_ring.dart`. 200 px. |
| `BreathCircle` | 150 px: outer ring dark.line r 72, inner circle calmFill + calm stroke r 50 scaling 0.85↔1.0 over 4 s. |
| `ProgressRing` | 260 px, 2 px track dark.raised, progress paper, round cap, starts at 12 o'clock. |
| `BottomNav` | h 72, top hairline, 3 items (Today ring icon, Rules sliders icon, Insights bars icon), label 11, active ink/500, inactive muted. |
| `Receipt` | white card radius 16 pad 18, mono 13, dotted leaders, dashed rule, total 15/500. |
| `PlanOption` | min h 72, radius 16, selected 1.5 px ink border + white bg, radio 20. |

Icons: simple 1.8 px stroke line icons drawn as in the HTML (`<svg>` paths can be ported to `CustomPainter` or use `lucide_icons`-style equivalents). No emoji.

## Screen notes
- **01 Pick apps** — padding 48/24/28; back button 44; progress = 3 bars 22×4. Title 30/500 two lines. Rows from real data. Footer: "N apps selected" muted 14 + total mono 14 loud; Continue; lock icon + "Your usage never leaves your phone." 13 muted.
- **02 Paywall** — close X top right (44). Title "Turn your phone down." Benefits list with calm 20 px icons. Plans pinned to the bottom. Prices are runtime strings.
- **03 Today** — see product spec. Bottom nav pinned. Gear icon (not in the drawing) goes left of the streak pill or top-right; keep 44 px target.
- **04 Pause** — dark, padding 48/24/28. Unlock section only when allowed.
- **05 Focus** — dark. Countdown in GeistMono 54/300.
- **06 Rules** — light. Toggle rows 56 h, limit rows 44 h.
- **07 Insights** — chart 120 px tall, 7 columns gap 10, bars radius 4 top. Receipt + share.

## Motion
- Durations 200 ms (UI), 4 s (breathing), 3 s (hold). Curves: `easeOutCubic`.
- Noise ring changes animate over 600 ms (lerp amplitude).
- Respect `MediaQuery.disableAnimations`.

## App icon & brand assets (in `assets/`)
| File | Use |
|---|---|
| `android/adaptive-foreground-1024.png` + `adaptive-background-1024.png` (#151515) + `adaptive-monochrome-1024.png` | Launcher adaptive icon (glyph sits inside the 66 dp safe zone) |
| `android/launcher-legacy-1024.png` | Legacy square launcher icon |
| `android/ic_stat_unloud.svg` / `-96.png` | Notification small icon (white on transparent) — convert SVG to a VectorDrawable |
| `store/play-store-icon-512.png` | Play listing icon (full-bleed; Play applies its own mask) |
| `store/feature-graphic-1024x500.png` | Play feature graphic |
| `logo/svg/*` | Wordmark (outlined paths), icon light/dark, mark, lockups — for splash, website, receipt share image |

`flutter_launcher_icons` config:
```yaml
flutter_launcher_icons:
  android: true
  ios: false
  image_path: "assets/android/launcher-legacy-1024.png"
  adaptive_icon_background: "#151515"
  adaptive_icon_foreground: "assets/android/adaptive-foreground-1024.png"
  adaptive_icon_monochrome: "assets/android/adaptive-monochrome-1024.png"
```
Splash (`flutter_native_splash`): `color: "#151515"`, `image: assets/android/splash-mark-288.png` (and the same for `android_12`).
