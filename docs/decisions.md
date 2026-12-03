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
