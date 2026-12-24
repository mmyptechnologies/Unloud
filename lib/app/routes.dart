/// Every route path in the app, in one place.
abstract final class Routes {
  static const welcome = '/welcome';
  static const onboardingUsage = '/onboarding/usage';
  static const onboardingApps = '/onboarding/apps';
  static const onboardingOverlay = '/onboarding/overlay';
  static const onboardingNotifications = '/onboarding/notifications';
  static const onboardingKeepRunning = '/onboarding/keep-running';
  static const paywall = '/paywall';
  static const billingInfo = '/billing-info';
  static const today = '/today';
  static const rules = '/rules';
  static const editQuietHours = '/rules/quiet/:id';
  static const editLimit = '/rules/limit/:package';
  static const editLoudApps = '/rules/apps';
  static const insights = '/insights';
  static const focusSetup = '/focus';
  static const focusRunning = '/focus/running';
  static const settings = '/settings';
  static const auth = '/auth';
  static const account = '/account';
  static const challenges = '/challenges';
  static const routines = '/routines';
  static const screenTime = '/screen-time';
  static const keepRunningHelp = '/settings/keep-running';
  static const blockingCheck = '/settings/blocking-check';

  /// Debug-only design gallery and pause-screen previews.
  static const gallery = '/debug/gallery';
  static const pausePreview = '/debug/pause/:reason';
  static const blockerDebug = '/debug/blocker';
}
