import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the user finished onboarding.
/// In-memory for M0; M3 persists it in SharedPreferences.
class OnboardingDone extends Notifier<bool> {
  @override
  bool build() => false;

  void complete() => state = true;
}

final onboardingDoneProvider = NotifierProvider<OnboardingDone, bool>(
  OnboardingDone.new,
);
