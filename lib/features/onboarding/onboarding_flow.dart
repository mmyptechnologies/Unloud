import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/onboarding_state.dart';
import '../../app/routes.dart';
import '../../data/providers.dart';

/// Last onboarding step: save, start the engine, show the paywall.
void finishOnboarding(BuildContext context, WidgetRef ref) {
  ref.read(onboardingDoneProvider.notifier).complete();
  unawaited(ref.read(rulesProvider.notifier).syncAndStart());
  context.go('${Routes.paywall}?source=onboarding');
}
