import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/ui/bottom_nav_shell.dart';
import '../features/focus/focus_screens.dart';
import '../features/insights/insights_screen.dart';
import '../features/onboarding/onboarding_placeholders.dart';
import '../features/onboarding/welcome_screen.dart';
import '../features/paywall/paywall_screen.dart';
import '../features/rules/rules_screens.dart';
import '../features/settings/settings_screens.dart';
import '../features/today/today_screen.dart';
import 'onboarding_state.dart';
import 'routes.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final onboardingDone = ValueNotifier(ref.read(onboardingDoneProvider));
  ref.listen(onboardingDoneProvider, (_, next) => onboardingDone.value = next);
  ref.onDispose(onboardingDone.dispose);

  return GoRouter(
    initialLocation: Routes.welcome,
    refreshListenable: onboardingDone,
    // Gates from docs/03-architecture.md. The usage-access and Pro gates
    // arrive with permissions (M3) and entitlements (M7).
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final inOnboarding =
          loc == Routes.welcome || loc.startsWith('/onboarding');
      if (!onboardingDone.value && !inOnboarding) return Routes.welcome;
      if (onboardingDone.value && loc == Routes.welcome) return Routes.today;
      return null;
    },
    routes: [
      GoRoute(path: Routes.welcome, builder: (_, _) => const WelcomeScreen()),
      for (final step in onboardingSteps.entries)
        GoRoute(path: step.key, builder: (_, _) => step.value),
      GoRoute(
        path: Routes.paywall,
        builder: (_, state) =>
            PaywallScreen(source: state.uri.queryParameters['source']),
      ),
      GoRoute(
        path: Routes.billingInfo,
        builder: (_, _) => const BillingInfoScreen(),
      ),
      GoRoute(path: Routes.settings, builder: (_, _) => const SettingsScreen()),
      GoRoute(
        path: Routes.focusSetup,
        builder: (_, _) => const FocusSetupScreen(),
      ),
      GoRoute(
        path: Routes.focusRunning,
        builder: (_, _) => const FocusRunningScreen(),
      ),
      GoRoute(
        path: Routes.editQuietHours,
        builder: (_, state) =>
            EditQuietHoursScreen(ruleId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: Routes.editLimit,
        builder: (_, state) =>
            EditLimitScreen(packageName: state.pathParameters['package']!),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => BottomNavShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.today,
                builder: (_, _) => const TodayScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.rules,
                builder: (_, _) => const RulesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.insights,
                builder: (_, _) => const InsightsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
