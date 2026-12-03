import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/onboarding_state.dart';
import '../../app/routes.dart';
import '../../core/ui/placeholder_screen.dart';
import '../../l10n/app_localizations.dart';

/// One onboarding step with a Continue button to the next route.
class OnboardingStepPlaceholder extends ConsumerWidget {
  const OnboardingStepPlaceholder({
    super.key,
    required this.title,
    required this.next,
    this.finishesOnboarding = false,
  });

  final String Function(AppLocalizations) title;
  final String next;
  final bool finishesOnboarding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return PlaceholderScreen(
      title: title(l10n),
      actions: [
        FilledButton(
          onPressed: () {
            if (finishesOnboarding) {
              ref.read(onboardingDoneProvider.notifier).complete();
            }
            context.go(next);
          },
          child: Text(l10n.continueLabel),
        ),
      ],
    );
  }
}

/// Order from docs/01-product-spec.md: usage → apps → overlay → notifications → paywall.
final onboardingSteps = <String, OnboardingStepPlaceholder>{
  Routes.onboardingUsage: OnboardingStepPlaceholder(
    title: (l) => l.screenUsageAccess,
    next: Routes.onboardingApps,
  ),
  Routes.onboardingApps: OnboardingStepPlaceholder(
    title: (l) => l.screenPickApps,
    next: Routes.onboardingOverlay,
  ),
  Routes.onboardingOverlay: OnboardingStepPlaceholder(
    title: (l) => l.screenDisplayOverApps,
    next: Routes.onboardingNotifications,
  ),
  Routes.onboardingNotifications: OnboardingStepPlaceholder(
    title: (l) => l.screenNotifications,
    next: Routes.onboardingKeepRunning,
  ),
  Routes.onboardingKeepRunning: OnboardingStepPlaceholder(
    title: (l) => l.screenKeepRunning,
    next: Routes.paywall,
    finishesOnboarding: true,
  ),
};
