/// Every route path in the app, in one place.
abstract final class Routes {
  static const welcome = '/welcome';
  static const onboardingUsage = '/onboarding/usage';
  static const onboardingOverlay = '/onboarding/overlay';
  static const onboardingNotifications = '/onboarding/notifications';
  static const onboardingApps = '/onboarding/apps';
  static const onboardingKeepRunning = '/onboarding/keep-running';
  static const paywall = '/paywall';
  static const billingInfo = '/billing-info';
  static const today = '/today';
  static const rules = '/rules';
  static const editQuietHours = '/rules/quiet/:id';
  static const editLimit = '/rules/limit/:package';
  static const insights = '/insights';
  static const focusSetup = '/focus';
  static const focusRunning = '/focus/running';
  static const settings = '/settings';
}
