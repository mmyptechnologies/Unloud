import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/ui/bottom_nav.dart';
import '../data/device.dart';
import '../data/fake_data.dart';
import '../data/models.dart';
import '../features/account/account_screen.dart';
import '../features/account/auth_screen.dart';
import '../features/focus/focus_screens.dart';
import '../features/growth/challenges_screen.dart';
import '../features/insights/screen_time_analysis_screen.dart';
import '../features/routines/routines_screen.dart';
import '../features/debug/blocker_debug_screen.dart';
import '../features/gallery/gallery_screen.dart';
import '../features/insights/insights_screen.dart';
import '../features/onboarding/keep_running_screen.dart';
import '../features/onboarding/permission_screen.dart';
import '../features/onboarding/pick_apps_screen.dart';
import '../features/onboarding/welcome_screen.dart';
import '../features/paywall/paywall_screen.dart';
import '../features/rules/rules_screens.dart';
import '../features/settings/blocking_check_screen.dart';
import '../features/settings/settings_screens.dart';
import '../features/shield/pause_screen.dart';
import '../features/today/today_screen.dart';
import 'onboarding_state.dart';
import 'routes.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final onboardingDone = ValueNotifier(ref.read(onboardingDoneProvider));
  ref.listen(onboardingDoneProvider, (_, next) => onboardingDone.value = next);
  ref.onDispose(onboardingDone.dispose);

  GoRoute simple(String path, Widget Function() build) =>
      GoRoute(path: path, builder: (_, _) => build());

  return GoRouter(
    initialLocation: onboardingDone.value ? Routes.today : Routes.welcome,
    refreshListenable: onboardingDone,
    // Gates from docs/03-architecture.md. The usage-access and Pro gates
    // arrive with permissions (M3) and entitlements (M7).
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final open =
          loc == Routes.welcome ||
          loc.startsWith('/onboarding') ||
          loc.startsWith('/debug');
      if (!onboardingDone.value && !open) return Routes.welcome;
      return null;
    },
    routes: [
      simple(Routes.welcome, () => const WelcomeScreen()),
      simple(
        Routes.onboardingUsage,
        () => PermissionScreen(
          // iPhone: one Screen Time request replaces Android's permissions.
          kind: ref.read(isIosProvider) && ref.read(deviceDataProvider)
              ? PermissionKind.screenTime
              : PermissionKind.usage,
          next: Routes.onboardingApps,
        ),
      ),
      simple(Routes.onboardingApps, () => const PickAppsScreen()),
      simple(Routes.editLoudApps, () => const PickAppsScreen(editing: true)),
      simple(
        Routes.onboardingOverlay,
        () => const PermissionScreen(
          kind: PermissionKind.overlay,
          next: Routes.onboardingNotifications,
        ),
      ),
      simple(
        Routes.onboardingNotifications,
        () => const PermissionScreen(
          kind: PermissionKind.notifications,
          next: Routes.onboardingKeepRunning,
        ),
      ),
      simple(Routes.onboardingKeepRunning, () => const KeepRunningScreen()),
      GoRoute(
        path: Routes.paywall,
        builder: (_, state) =>
            PaywallScreen(source: state.uri.queryParameters['source']),
      ),
      simple(Routes.billingInfo, () => const BillingInfoScreen()),
      simple(Routes.settings, () => const SettingsScreen()),
      GoRoute(
        path: Routes.auth,
        builder: (_, state) =>
            AuthScreen(returnTo: state.uri.queryParameters['returnTo']),
      ),
      simple(Routes.account, () => const AccountScreen()),
      simple(Routes.challenges, () => const ChallengesScreen()),
      simple(Routes.routines, () => const RoutinesScreen()),
      simple(Routes.screenTime, () => const ScreenTimeAnalysisScreen()),
      simple(
        Routes.keepRunningHelp,
        () => const KeepRunningScreen(inOnboarding: false),
      ),
      simple(Routes.blockingCheck, () => const BlockingCheckScreen()),
      simple(Routes.focusSetup, () => const FocusSetupScreen()),
      simple(Routes.focusRunning, () => const FocusRunningScreen()),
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
      if (kDebugMode) ...[
        simple(Routes.gallery, () => const GalleryScreen()),
        simple(Routes.blockerDebug, () => const BlockerDebugScreen()),
        GoRoute(
          path: Routes.pausePreview,
          builder: (context, state) {
            final reason = BlockReason.values.byName(
              state.pathParameters['reason']!,
            );
            return PauseScreen(
              shield: FakeData.shield(reason, DateTime.now()),
              onClose: () => context.pop(),
              onUnlock: (_) => context.pop(),
            );
          },
        ),
      ],
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => BottomNavShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [simple(Routes.today, () => const TodayScreen())],
          ),
          StatefulShellBranch(
            routes: [simple(Routes.rules, () => const RulesScreen())],
          ),
          StatefulShellBranch(
            routes: [simple(Routes.insights, () => const InsightsScreen())],
          ),
        ],
      ),
    ],
  );
});
