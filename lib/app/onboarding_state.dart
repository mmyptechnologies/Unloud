import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/device.dart';

/// Whether the user finished onboarding. Saved on the phone.
class OnboardingDone extends Notifier<bool> {
  @override
  bool build() =>
      ref.read(prefsProvider)?.getBool(PrefKeys.onboardingDone) ?? false;

  void complete() {
    if (state) return;
    state = true;
    final prefs = ref.read(prefsProvider);
    prefs?.setBool(PrefKeys.onboardingDone, true);
    if (prefs?.getString(PrefKeys.installedOn) == null) {
      final now = DateTime.now();
      prefs?.setString(
        PrefKeys.installedOn,
        DateTime(now.year, now.month, now.day).toIso8601String(),
      );
    }
  }
}

final onboardingDoneProvider = NotifierProvider<OnboardingDone, bool>(
  OnboardingDone.new,
);
