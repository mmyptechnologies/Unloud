// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Unloud';

  @override
  String get tagline => 'Less phone, more life.';

  @override
  String get getStarted => 'Get started';

  @override
  String get continueLabel => 'Continue';

  @override
  String get backLabel => 'Back';

  @override
  String get closeLabel => 'Close';

  @override
  String get saveLabel => 'Save';

  @override
  String get notNow => 'Not now';

  @override
  String get navToday => 'Today';

  @override
  String get navRules => 'Rules';

  @override
  String get navInsights => 'Insights';

  @override
  String get settingsTooltip => 'Settings';

  @override
  String get comingLater => 'This arrives in a later update.';

  @override
  String stepOf(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get permUsageTitle => 'Unloud needs Usage Access';

  @override
  String get permUsageBody =>
      'To block the apps you picked, Unloud checks which app is open and how long you\'ve used it today.';

  @override
  String get permOverlayTitle => 'Unloud needs to display over other apps';

  @override
  String get permOverlayBody =>
      'Unloud uses this to show the pause screen on top of a blocked app.';

  @override
  String get permNotificationsTitle => 'Allow notifications';

  @override
  String get permNotificationsBody =>
      'Unloud tells you when a limit is about to run out and when a quiet session ends. Nothing else.';

  @override
  String get permStaysOnPhone =>
      'This information stays on your phone and is never uploaded.';

  @override
  String get permContinue => 'Continue to settings';

  @override
  String get pickTitle => 'Which apps distract you most?';

  @override
  String get pickBody =>
      'Pick the apps you open without thinking. Unloud will help you pause and limit these.';

  @override
  String pickPerDay(String time) {
    return '$time a day';
  }

  @override
  String pickSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count apps selected',
      one: '1 app selected',
      zero: 'No apps selected',
    );
    return '$_temp0';
  }

  @override
  String get privacyLine => 'Your usage never leaves your phone.';

  @override
  String get keepRunningTitle => 'Keep Unloud running';

  @override
  String get keepRunningBody =>
      'Some phones close apps in the background to save battery. If blocking stops working, allow Unloud to run in the background.';

  @override
  String get keepRunningSteps =>
      'Settings › Apps › Unloud › Battery › Unrestricted';

  @override
  String get keepRunningOem =>
      'On Xiaomi, Realme, Oppo and Vivo, also turn on Autostart for Unloud.';

  @override
  String get paywallTitle => 'Turn your phone down.';

  @override
  String get paywallSubtitle => 'Everything in Unloud, free for 3 days.';

  @override
  String get benefitBlock => 'Block distracting apps and websites';

  @override
  String get benefitQuiet => 'Quiet hours for sleep, mornings, work';

  @override
  String get benefitLimits => 'Daily limits on every app';

  @override
  String get benefitInsights => 'Focus sessions, insights, daily receipts';

  @override
  String get planYearly => 'Yearly';

  @override
  String planYearlySub(String perMonth) {
    return '$perMonth a month · 3 days free';
  }

  @override
  String get planMonthly => 'Monthly';

  @override
  String get planMonthlySub => 'Billed every month';

  @override
  String get startTrial => 'Start 3-day free trial';

  @override
  String trialFinePrint(String price) {
    return 'Free for 3 days, then $price/year. Cancel anytime in Google Play.';
  }

  @override
  String monthlyFinePrint(String price) {
    return '$price/month. Cancel anytime in Google Play.';
  }

  @override
  String get restore => 'Restore';

  @override
  String get terms => 'Terms';

  @override
  String get privacy => 'Privacy';

  @override
  String quietDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count quiet days',
      one: '1 quiet day',
    );
    return '$_temp0';
  }

  @override
  String get noiseCaption => 'Scroll and it gets noisy. Rest and it settles.';

  @override
  String get statLoudTime => 'Distracting time';

  @override
  String get statPickups => 'Pickups';

  @override
  String get statLeftToday => 'Left today';

  @override
  String get loudAppsToday => 'Distracting apps today';

  @override
  String get goQuiet => 'Go quiet';

  @override
  String get rulesTitle => 'Quiet rules';

  @override
  String get newRule => 'New rule';

  @override
  String get sectionQuietHours => 'Quiet hours';

  @override
  String get sectionDailyLimits => 'Daily limits';

  @override
  String get changeLoudApps => 'Change blocked apps';

  @override
  String get sectionProtection => 'Protection';

  @override
  String minutesShort(int minutes) {
    return '$minutes min';
  }

  @override
  String get strictMode => 'Strict mode';

  @override
  String get strictModeSub => 'No unlocks during quiet hours';

  @override
  String get editRuleTitle => 'Quiet hours';

  @override
  String get newRuleTitle => 'New quiet hours';

  @override
  String get ruleName => 'Name';

  @override
  String get ruleStarts => 'Starts';

  @override
  String get ruleEnds => 'Ends';

  @override
  String get ruleDays => 'Days';

  @override
  String get ruleApps => 'Apps';

  @override
  String get ruleAllLoudApps => 'All distracting apps';

  @override
  String get deleteRule => 'Delete rule';

  @override
  String get newRuleDefaultName => 'Quiet time';

  @override
  String get weekdayLetters => 'M,T,W,T,F,S,S';

  @override
  String get weekdayNames =>
      'Monday,Tuesday,Wednesday,Thursday,Friday,Saturday,Sunday';

  @override
  String get editLimitTitle => 'Daily limit';

  @override
  String editLimitBody(int minutes, String app) {
    return 'After $minutes minutes a day, $app stays quiet until midnight.';
  }

  @override
  String get decrease => 'Decrease';

  @override
  String get increase => 'Increase';

  @override
  String get focusSetupTitle => 'Go quiet';

  @override
  String get focusSetupBody =>
      'Every distracting app stays blocked until the timer ends.';

  @override
  String get focusLength => 'Length';

  @override
  String get focusCustom => 'Custom';

  @override
  String get focusLabel => 'Label';

  @override
  String get focusDefaultLabel => 'Deep work';

  @override
  String get focusStrictSub => 'No way to end early';

  @override
  String get focusStart => 'Start';

  @override
  String get goingQuiet => 'Going quiet';

  @override
  String focusOf(String total) {
    return 'of $total';
  }

  @override
  String focusSilenced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count apps silenced',
      one: '1 app silenced',
    );
    return '$_temp0';
  }

  @override
  String get holdToEnd => 'Hold to end early';

  @override
  String get holdToEndAction => 'end the session early';

  @override
  String focusStrictLine(String time) {
    return 'Strict mode · no unlocks till $time';
  }

  @override
  String focusDone(int minutes) {
    return 'You were quiet for $minutes minutes.';
  }

  @override
  String get reasonLimit => 'Daily limit';

  @override
  String get reasonQuietHours => 'Quiet hours';

  @override
  String get reasonFocus => 'Going quiet';

  @override
  String pauseTitleLimit(String app) {
    return '$app is quiet for today.';
  }

  @override
  String pauseTitleQuiet(String app, String time) {
    return '$app is quiet until $time.';
  }

  @override
  String pauseTitleFocus(int minutes) {
    return 'You\'re going quiet. $minutes min left.';
  }

  @override
  String pauseBodyLimit(int used, int limit) {
    return 'You\'ve used $used of $limit minutes. It opens again at midnight.';
  }

  @override
  String get pauseBodyQuiet =>
      'Your quiet hours are on. Distracting apps open again when they end.';

  @override
  String get pauseBodyFocus =>
      'Every distracting app is resting until your session ends.';

  @override
  String get breatheIn => 'Breathe in';

  @override
  String get breatheOut => 'Breathe out';

  @override
  String get breathCaption => 'One slow breath before you decide.';

  @override
  String closeApp(String app) {
    return 'Close $app';
  }

  @override
  String get openAnywayFor => 'Open anyway for';

  @override
  String holdToOpen(int minutes) {
    return 'Hold to open for $minutes min';
  }

  @override
  String holdToOpenAction(String app, int minutes) {
    return 'open $app for $minutes minutes';
  }

  @override
  String unlocksLeft(int left, int max) {
    return '$left of $max unlocks left today';
  }

  @override
  String get strictIsOn => 'Strict mode is on';

  @override
  String get noUnlocksLeft => 'No unlocks left today';

  @override
  String minuteChip(int minutes) {
    return '${minutes}m';
  }

  @override
  String get insightsTitle => 'Insights';

  @override
  String get week => 'Week';

  @override
  String get month => 'Month';

  @override
  String get loudTimeLast7 => 'distracting time, last 7 days';

  @override
  String get loudTimeLast30 => 'distracting time, last 30 days';

  @override
  String vsWeekBefore(String delta) {
    return '$delta vs the week before';
  }

  @override
  String vsMonthBefore(String delta) {
    return '$delta vs the month before';
  }

  @override
  String chartSemantics(int days, String today) {
    return 'Loud time per day for the last $days days; today is $today';
  }

  @override
  String get todaysReceipt => 'Today\'s receipt';

  @override
  String get opensBlocked => 'Opens blocked';

  @override
  String get loudTimeTotal => 'Distracting time';

  @override
  String get shareReceipt => 'Share receipt';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get sectionAccount => 'Account';

  @override
  String get accountGuest => 'Guest';

  @override
  String get accountGuestSub =>
      'Sign in with Google to keep your plan on a new phone';

  @override
  String get sectionSubscription => 'Subscription';

  @override
  String get restorePurchases => 'Restore purchases';

  @override
  String get manageSubscription => 'Manage subscription';

  @override
  String get billingInfo => 'Billing info';

  @override
  String get sectionHelp => 'Help';

  @override
  String get keepRunningRow => 'Keep Unloud running';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get termsOfService => 'Terms of service';

  @override
  String get contactSupport => 'Contact support';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get version => 'Version';

  @override
  String get designGallery => 'Design gallery';

  @override
  String get billingInfoTitle => 'Billing info';

  @override
  String get billingInfoBody =>
      'In India and some other countries you can pay for Unloud with Google Play or directly with Unloud through Razorpay (UPI, cards). Prices are the same. Payments made through Unloud are managed from this Settings screen; Google Play payments are managed in Google Play.';

  @override
  String get galleryTitle => 'Design gallery';

  @override
  String get galleryBody => 'Every screen with fake data. Debug builds only.';

  @override
  String get permScreenTimeTitle => 'Unloud needs Screen Time access';

  @override
  String get permScreenTimeBody =>
      'Unloud uses Apple\'s Screen Time to pause the apps you pick. Apple keeps that list private: Unloud never sees which apps you use.';

  @override
  String get permAllow => 'Allow Screen Time';

  @override
  String get permDeniedUsage =>
      'Without usage access Unloud can\'t see your loud apps, so it can\'t block them. You can turn it on later from Settings.';

  @override
  String get permDeniedOverlay =>
      'Without this Unloud can\'t show the pause screen, so blocked apps stay open. You can turn it on later from Settings.';

  @override
  String get permDeniedNotifications =>
      'You won\'t get a warning before a limit runs out or a note when a quiet session ends.';

  @override
  String get permDeniedScreenTime =>
      'Without Screen Time access Unloud can\'t pause apps on this iPhone. You can allow it later in Settings.';

  @override
  String get loadingApps => 'Loading your apps…';

  @override
  String get pickIosBody =>
      'Choose the apps you open without thinking. Apple\'s picker keeps your choices private, even from Unloud.';

  @override
  String get pickIosChoose => 'Choose apps';

  @override
  String get pickIosChange => 'Change apps';

  @override
  String pickIosSummary(int apps, int categories) {
    String _temp0 = intl.Intl.pluralLogic(
      apps,
      locale: localeName,
      other: '$apps apps',
      one: '1 app',
    );
    String _temp1 = intl.Intl.pluralLogic(
      categories,
      locale: localeName,
      other: '$categories categories',
      one: '1 category',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get keepRunningAllow => 'Allow background running';

  @override
  String get keepRunningAllowed => 'Background running is allowed';

  @override
  String get keepRunningOpenAutostart => 'Open autostart settings';

  @override
  String get keepRunningXiaomi =>
      'Settings › Apps › Unloud › Other permissions › turn on Display pop-up windows while running in the background. Then turn on Autostart, and set Battery saver to No restrictions.';

  @override
  String get keepRunningOppo =>
      'Settings › Apps › Unloud › turn on Allow auto launch, Allow background activity and Floating windows.';

  @override
  String get keepRunningVivo =>
      'Settings › Apps › Unloud › Permissions › turn on Display pop-up windows while running in the background. Then i Manager › Autostart manager › turn on Unloud.';

  @override
  String get keepRunningSamsung =>
      'Settings › Battery › Background usage limits › Never sleeping apps › add Unloud.';

  @override
  String get keepRunningOnePlus =>
      'Settings › Battery › Battery optimisation › Unloud › Don\'t optimise. Then Settings › Apps › Unloud › turn on Auto-launch.';

  @override
  String get blockingOff =>
      'Blocking is off: Unloud needs usage access and display over other apps.';

  @override
  String get fixPermissions => 'Fix';

  @override
  String get engineStopped =>
      'Blocking stopped: your phone closed Unloud in the background.';

  @override
  String get engineStoppedAction => 'Check';

  @override
  String get shareUrl => 'unloud.app';

  @override
  String get blockingCheck => 'Blocking check';

  @override
  String get blockingCheckBody =>
      'What Unloud sees right now. Open one of your loud apps, come back here and check again.';

  @override
  String get checkUsage => 'Usage access';

  @override
  String get checkOverlay => 'Display over other apps';

  @override
  String get checkBattery => 'Background running';

  @override
  String get checkService => 'Unloud running';

  @override
  String get checkLoudApps => 'Blocked apps';

  @override
  String get checkLastApp => 'Last app seen';

  @override
  String get checkLastBlock => 'Last pause screen';

  @override
  String get checkOn => 'On';

  @override
  String get checkOff => 'Off';

  @override
  String get checkNever => 'Never';

  @override
  String get checkStart => 'Start Unloud';

  @override
  String get checkRefresh => 'Check again';

  @override
  String checkShownActivity(String time) {
    return '$time, shown';
  }

  @override
  String checkShownOverlay(String time) {
    return '$time, shown over the app';
  }

  @override
  String checkShownFailed(String time) {
    return '$time, the phone stopped it';
  }
}
