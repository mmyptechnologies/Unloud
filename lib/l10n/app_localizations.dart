import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Unloud'**
  String get appName;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Less phone, more life.'**
  String get tagline;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get getStarted;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @backLabel.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get backLabel;

  /// No description provided for @closeLabel.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeLabel;

  /// No description provided for @saveLabel.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveLabel;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @navToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get navToday;

  /// No description provided for @navRules.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get navRules;

  /// No description provided for @navInsights.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get navInsights;

  /// No description provided for @settingsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTooltip;

  /// No description provided for @comingLater.
  ///
  /// In en, this message translates to:
  /// **'This arrives in a later update.'**
  String get comingLater;

  /// No description provided for @stepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String stepOf(int step, int total);

  /// No description provided for @permUsageTitle.
  ///
  /// In en, this message translates to:
  /// **'Unloud needs Usage Access'**
  String get permUsageTitle;

  /// No description provided for @permUsageBody.
  ///
  /// In en, this message translates to:
  /// **'To block the apps you picked, Unloud checks which app is open and how long you\'ve used it today.'**
  String get permUsageBody;

  /// No description provided for @permOverlayTitle.
  ///
  /// In en, this message translates to:
  /// **'Unloud needs to display over other apps'**
  String get permOverlayTitle;

  /// No description provided for @permOverlayBody.
  ///
  /// In en, this message translates to:
  /// **'Unloud uses this to show the pause screen on top of a blocked app.'**
  String get permOverlayBody;

  /// No description provided for @permNotificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get permNotificationsTitle;

  /// No description provided for @permNotificationsBody.
  ///
  /// In en, this message translates to:
  /// **'Unloud tells you when a limit is about to run out and when a quiet session ends. Nothing else.'**
  String get permNotificationsBody;

  /// No description provided for @permStaysOnPhone.
  ///
  /// In en, this message translates to:
  /// **'This information stays on your phone and is never uploaded.'**
  String get permStaysOnPhone;

  /// No description provided for @permContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue to settings'**
  String get permContinue;

  /// No description provided for @pickTitle.
  ///
  /// In en, this message translates to:
  /// **'Which apps distract you most?'**
  String get pickTitle;

  /// No description provided for @pickBody.
  ///
  /// In en, this message translates to:
  /// **'Pick the apps you open without thinking. Unloud will help you pause and limit these.'**
  String get pickBody;

  /// No description provided for @pickPerDay.
  ///
  /// In en, this message translates to:
  /// **'{time} a day'**
  String pickPerDay(String time);

  /// No description provided for @pickSelected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No apps selected} =1{1 app selected} other{{count} apps selected}}'**
  String pickSelected(int count);

  /// No description provided for @privacyLine.
  ///
  /// In en, this message translates to:
  /// **'Your usage never leaves your phone.'**
  String get privacyLine;

  /// No description provided for @keepRunningTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep Unloud running'**
  String get keepRunningTitle;

  /// No description provided for @keepRunningBody.
  ///
  /// In en, this message translates to:
  /// **'Some phones close apps in the background to save battery. If blocking stops working, allow Unloud to run in the background.'**
  String get keepRunningBody;

  /// No description provided for @keepRunningSteps.
  ///
  /// In en, this message translates to:
  /// **'Settings › Apps › Unloud › Battery › Unrestricted'**
  String get keepRunningSteps;

  /// No description provided for @keepRunningOem.
  ///
  /// In en, this message translates to:
  /// **'On Xiaomi, Realme, Oppo and Vivo, also turn on Autostart for Unloud.'**
  String get keepRunningOem;

  /// No description provided for @paywallTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn your phone down.'**
  String get paywallTitle;

  /// No description provided for @paywallSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Everything in Unloud, free for 3 days.'**
  String get paywallSubtitle;

  /// No description provided for @benefitBlock.
  ///
  /// In en, this message translates to:
  /// **'Block distracting apps and websites'**
  String get benefitBlock;

  /// No description provided for @benefitQuiet.
  ///
  /// In en, this message translates to:
  /// **'Quiet hours for sleep, mornings, work'**
  String get benefitQuiet;

  /// No description provided for @benefitLimits.
  ///
  /// In en, this message translates to:
  /// **'Daily limits on every app'**
  String get benefitLimits;

  /// No description provided for @benefitInsights.
  ///
  /// In en, this message translates to:
  /// **'Focus sessions, insights, daily receipts'**
  String get benefitInsights;

  /// No description provided for @planYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get planYearly;

  /// No description provided for @planYearlySub.
  ///
  /// In en, this message translates to:
  /// **'{perMonth} a month · 3 days free'**
  String planYearlySub(String perMonth);

  /// No description provided for @planMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get planMonthly;

  /// No description provided for @planMonthlySub.
  ///
  /// In en, this message translates to:
  /// **'Billed every month'**
  String get planMonthlySub;

  /// No description provided for @startTrial.
  ///
  /// In en, this message translates to:
  /// **'Start 3-day free trial'**
  String get startTrial;

  /// No description provided for @trialFinePrint.
  ///
  /// In en, this message translates to:
  /// **'Free for 3 days, then {price}/year. Cancel anytime in Google Play.'**
  String trialFinePrint(String price);

  /// No description provided for @monthlyFinePrint.
  ///
  /// In en, this message translates to:
  /// **'{price}/month. Cancel anytime in Google Play.'**
  String monthlyFinePrint(String price);

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @terms.
  ///
  /// In en, this message translates to:
  /// **'Terms'**
  String get terms;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @quietDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 quiet day} other{{count} quiet days}}'**
  String quietDays(int count);

  /// No description provided for @noiseCaption.
  ///
  /// In en, this message translates to:
  /// **'Scroll and it gets noisy. Rest and it settles.'**
  String get noiseCaption;

  /// No description provided for @statLoudTime.
  ///
  /// In en, this message translates to:
  /// **'Distracting time'**
  String get statLoudTime;

  /// No description provided for @statPickups.
  ///
  /// In en, this message translates to:
  /// **'Pickups'**
  String get statPickups;

  /// No description provided for @statLeftToday.
  ///
  /// In en, this message translates to:
  /// **'Left today'**
  String get statLeftToday;

  /// No description provided for @loudAppsToday.
  ///
  /// In en, this message translates to:
  /// **'Distracting apps today'**
  String get loudAppsToday;

  /// No description provided for @goQuiet.
  ///
  /// In en, this message translates to:
  /// **'Go quiet'**
  String get goQuiet;

  /// No description provided for @rulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Quiet rules'**
  String get rulesTitle;

  /// No description provided for @newRule.
  ///
  /// In en, this message translates to:
  /// **'New rule'**
  String get newRule;

  /// No description provided for @sectionQuietHours.
  ///
  /// In en, this message translates to:
  /// **'Quiet hours'**
  String get sectionQuietHours;

  /// No description provided for @sectionDailyLimits.
  ///
  /// In en, this message translates to:
  /// **'Daily limits'**
  String get sectionDailyLimits;

  /// Row at the end of Daily limits on Rules; opens the app picker.
  ///
  /// In en, this message translates to:
  /// **'Change blocked apps'**
  String get changeLoudApps;

  /// No description provided for @sectionProtection.
  ///
  /// In en, this message translates to:
  /// **'Protection'**
  String get sectionProtection;

  /// No description provided for @minutesShort.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String minutesShort(int minutes);

  /// No description provided for @strictMode.
  ///
  /// In en, this message translates to:
  /// **'Strict mode'**
  String get strictMode;

  /// No description provided for @strictModeSub.
  ///
  /// In en, this message translates to:
  /// **'No unlocks during quiet hours'**
  String get strictModeSub;

  /// No description provided for @editRuleTitle.
  ///
  /// In en, this message translates to:
  /// **'Quiet hours'**
  String get editRuleTitle;

  /// No description provided for @newRuleTitle.
  ///
  /// In en, this message translates to:
  /// **'New quiet hours'**
  String get newRuleTitle;

  /// No description provided for @ruleName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get ruleName;

  /// No description provided for @ruleStarts.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get ruleStarts;

  /// No description provided for @ruleEnds.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get ruleEnds;

  /// No description provided for @ruleDays.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get ruleDays;

  /// No description provided for @ruleApps.
  ///
  /// In en, this message translates to:
  /// **'Apps'**
  String get ruleApps;

  /// No description provided for @ruleAllLoudApps.
  ///
  /// In en, this message translates to:
  /// **'All distracting apps'**
  String get ruleAllLoudApps;

  /// No description provided for @deleteRule.
  ///
  /// In en, this message translates to:
  /// **'Delete rule'**
  String get deleteRule;

  /// No description provided for @newRuleDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Quiet time'**
  String get newRuleDefaultName;

  /// No description provided for @weekdayLetters.
  ///
  /// In en, this message translates to:
  /// **'M,T,W,T,F,S,S'**
  String get weekdayLetters;

  /// No description provided for @weekdayNames.
  ///
  /// In en, this message translates to:
  /// **'Monday,Tuesday,Wednesday,Thursday,Friday,Saturday,Sunday'**
  String get weekdayNames;

  /// No description provided for @editLimitTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily limit'**
  String get editLimitTitle;

  /// No description provided for @editLimitBody.
  ///
  /// In en, this message translates to:
  /// **'After {minutes} minutes a day, {app} stays quiet until midnight.'**
  String editLimitBody(int minutes, String app);

  /// No description provided for @decrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get decrease;

  /// No description provided for @increase.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get increase;

  /// No description provided for @focusSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Go quiet'**
  String get focusSetupTitle;

  /// No description provided for @focusSetupBody.
  ///
  /// In en, this message translates to:
  /// **'Every distracting app stays blocked until the timer ends.'**
  String get focusSetupBody;

  /// No description provided for @focusLength.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get focusLength;

  /// No description provided for @focusCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get focusCustom;

  /// No description provided for @focusLabel.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get focusLabel;

  /// No description provided for @focusDefaultLabel.
  ///
  /// In en, this message translates to:
  /// **'Deep work'**
  String get focusDefaultLabel;

  /// No description provided for @focusStrictSub.
  ///
  /// In en, this message translates to:
  /// **'No way to end early'**
  String get focusStrictSub;

  /// No description provided for @focusStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get focusStart;

  /// No description provided for @goingQuiet.
  ///
  /// In en, this message translates to:
  /// **'Going quiet'**
  String get goingQuiet;

  /// No description provided for @focusOf.
  ///
  /// In en, this message translates to:
  /// **'of {total}'**
  String focusOf(String total);

  /// No description provided for @focusSilenced.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 app silenced} other{{count} apps silenced}}'**
  String focusSilenced(int count);

  /// No description provided for @holdToEnd.
  ///
  /// In en, this message translates to:
  /// **'Hold to end early'**
  String get holdToEnd;

  /// No description provided for @holdToEndAction.
  ///
  /// In en, this message translates to:
  /// **'end the session early'**
  String get holdToEndAction;

  /// No description provided for @focusStrictLine.
  ///
  /// In en, this message translates to:
  /// **'Strict mode · no unlocks till {time}'**
  String focusStrictLine(String time);

  /// No description provided for @focusDone.
  ///
  /// In en, this message translates to:
  /// **'You were quiet for {minutes} minutes.'**
  String focusDone(int minutes);

  /// No description provided for @reasonLimit.
  ///
  /// In en, this message translates to:
  /// **'Daily limit'**
  String get reasonLimit;

  /// No description provided for @reasonQuietHours.
  ///
  /// In en, this message translates to:
  /// **'Quiet hours'**
  String get reasonQuietHours;

  /// No description provided for @reasonFocus.
  ///
  /// In en, this message translates to:
  /// **'Going quiet'**
  String get reasonFocus;

  /// No description provided for @pauseTitleLimit.
  ///
  /// In en, this message translates to:
  /// **'{app} is quiet for today.'**
  String pauseTitleLimit(String app);

  /// No description provided for @pauseTitleQuiet.
  ///
  /// In en, this message translates to:
  /// **'{app} is quiet until {time}.'**
  String pauseTitleQuiet(String app, String time);

  /// No description provided for @pauseTitleFocus.
  ///
  /// In en, this message translates to:
  /// **'You\'re going quiet. {minutes} min left.'**
  String pauseTitleFocus(int minutes);

  /// No description provided for @pauseBodyLimit.
  ///
  /// In en, this message translates to:
  /// **'You\'ve used {used} of {limit} minutes. It opens again at midnight.'**
  String pauseBodyLimit(int used, int limit);

  /// No description provided for @pauseBodyQuiet.
  ///
  /// In en, this message translates to:
  /// **'Your quiet hours are on. Distracting apps open again when they end.'**
  String get pauseBodyQuiet;

  /// No description provided for @pauseBodyFocus.
  ///
  /// In en, this message translates to:
  /// **'Every distracting app is resting until your session ends.'**
  String get pauseBodyFocus;

  /// No description provided for @breatheIn.
  ///
  /// In en, this message translates to:
  /// **'Breathe in'**
  String get breatheIn;

  /// No description provided for @breatheOut.
  ///
  /// In en, this message translates to:
  /// **'Breathe out'**
  String get breatheOut;

  /// No description provided for @breathCaption.
  ///
  /// In en, this message translates to:
  /// **'One slow breath before you decide.'**
  String get breathCaption;

  /// No description provided for @closeApp.
  ///
  /// In en, this message translates to:
  /// **'Close {app}'**
  String closeApp(String app);

  /// No description provided for @openAnywayFor.
  ///
  /// In en, this message translates to:
  /// **'Open anyway for'**
  String get openAnywayFor;

  /// No description provided for @holdToOpen.
  ///
  /// In en, this message translates to:
  /// **'Hold to open for {minutes} min'**
  String holdToOpen(int minutes);

  /// No description provided for @holdToOpenAction.
  ///
  /// In en, this message translates to:
  /// **'open {app} for {minutes} minutes'**
  String holdToOpenAction(String app, int minutes);

  /// No description provided for @unlocksLeft.
  ///
  /// In en, this message translates to:
  /// **'{left} of {max} unlocks left today'**
  String unlocksLeft(int left, int max);

  /// No description provided for @strictIsOn.
  ///
  /// In en, this message translates to:
  /// **'Strict mode is on'**
  String get strictIsOn;

  /// No description provided for @noUnlocksLeft.
  ///
  /// In en, this message translates to:
  /// **'No unlocks left today'**
  String get noUnlocksLeft;

  /// No description provided for @minuteChip.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String minuteChip(int minutes);

  /// No description provided for @insightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get insightsTitle;

  /// No description provided for @week.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get week;

  /// No description provided for @month.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get month;

  /// No description provided for @loudTimeLast7.
  ///
  /// In en, this message translates to:
  /// **'distracting time, last 7 days'**
  String get loudTimeLast7;

  /// No description provided for @loudTimeLast30.
  ///
  /// In en, this message translates to:
  /// **'distracting time, last 30 days'**
  String get loudTimeLast30;

  /// No description provided for @vsWeekBefore.
  ///
  /// In en, this message translates to:
  /// **'{delta} vs the week before'**
  String vsWeekBefore(String delta);

  /// No description provided for @vsMonthBefore.
  ///
  /// In en, this message translates to:
  /// **'{delta} vs the month before'**
  String vsMonthBefore(String delta);

  /// No description provided for @chartSemantics.
  ///
  /// In en, this message translates to:
  /// **'Loud time per day for the last {days} days; today is {today}'**
  String chartSemantics(int days, String today);

  /// No description provided for @todaysReceipt.
  ///
  /// In en, this message translates to:
  /// **'Today\'s receipt'**
  String get todaysReceipt;

  /// No description provided for @opensBlocked.
  ///
  /// In en, this message translates to:
  /// **'Opens blocked'**
  String get opensBlocked;

  /// No description provided for @loudTimeTotal.
  ///
  /// In en, this message translates to:
  /// **'Distracting time'**
  String get loudTimeTotal;

  /// No description provided for @shareReceipt.
  ///
  /// In en, this message translates to:
  /// **'Share receipt'**
  String get shareReceipt;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @sectionAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get sectionAccount;

  /// No description provided for @accountGuest.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get accountGuest;

  /// No description provided for @accountGuestSub.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google to keep your plan on a new phone'**
  String get accountGuestSub;

  /// No description provided for @sectionSubscription.
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get sectionSubscription;

  /// No description provided for @restorePurchases.
  ///
  /// In en, this message translates to:
  /// **'Restore purchases'**
  String get restorePurchases;

  /// No description provided for @manageSubscription.
  ///
  /// In en, this message translates to:
  /// **'Manage subscription'**
  String get manageSubscription;

  /// No description provided for @billingInfo.
  ///
  /// In en, this message translates to:
  /// **'Billing info'**
  String get billingInfo;

  /// No description provided for @sectionHelp.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get sectionHelp;

  /// No description provided for @keepRunningRow.
  ///
  /// In en, this message translates to:
  /// **'Keep Unloud running'**
  String get keepRunningRow;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @termsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms of service'**
  String get termsOfService;

  /// No description provided for @contactSupport.
  ///
  /// In en, this message translates to:
  /// **'Contact support'**
  String get contactSupport;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @designGallery.
  ///
  /// In en, this message translates to:
  /// **'Design gallery'**
  String get designGallery;

  /// No description provided for @billingInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Billing info'**
  String get billingInfoTitle;

  /// No description provided for @billingInfoBody.
  ///
  /// In en, this message translates to:
  /// **'In India and some other countries you can pay for Unloud with Google Play or directly with Unloud through Razorpay (UPI, cards). Prices are the same. Payments made through Unloud are managed from this Settings screen; Google Play payments are managed in Google Play.'**
  String get billingInfoBody;

  /// No description provided for @galleryTitle.
  ///
  /// In en, this message translates to:
  /// **'Design gallery'**
  String get galleryTitle;

  /// No description provided for @galleryBody.
  ///
  /// In en, this message translates to:
  /// **'Every screen with fake data. Debug builds only.'**
  String get galleryBody;

  /// No description provided for @permScreenTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Unloud needs Screen Time access'**
  String get permScreenTimeTitle;

  /// No description provided for @permScreenTimeBody.
  ///
  /// In en, this message translates to:
  /// **'Unloud uses Apple\'s Screen Time to pause the apps you pick. Apple keeps that list private: Unloud never sees which apps you use.'**
  String get permScreenTimeBody;

  /// No description provided for @permAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow Screen Time'**
  String get permAllow;

  /// No description provided for @permDeniedUsage.
  ///
  /// In en, this message translates to:
  /// **'Without usage access Unloud can\'t see your loud apps, so it can\'t block them. You can turn it on later from Settings.'**
  String get permDeniedUsage;

  /// No description provided for @permDeniedOverlay.
  ///
  /// In en, this message translates to:
  /// **'Without this Unloud can\'t show the pause screen, so blocked apps stay open. You can turn it on later from Settings.'**
  String get permDeniedOverlay;

  /// No description provided for @permDeniedNotifications.
  ///
  /// In en, this message translates to:
  /// **'You won\'t get a warning before a limit runs out or a note when a quiet session ends.'**
  String get permDeniedNotifications;

  /// No description provided for @permDeniedScreenTime.
  ///
  /// In en, this message translates to:
  /// **'Without Screen Time access Unloud can\'t pause apps on this iPhone. You can allow it later in Settings.'**
  String get permDeniedScreenTime;

  /// No description provided for @loadingApps.
  ///
  /// In en, this message translates to:
  /// **'Loading your apps…'**
  String get loadingApps;

  /// No description provided for @pickIosBody.
  ///
  /// In en, this message translates to:
  /// **'Choose the apps you open without thinking. Apple\'s picker keeps your choices private, even from Unloud.'**
  String get pickIosBody;

  /// No description provided for @pickIosChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose apps'**
  String get pickIosChoose;

  /// No description provided for @pickIosChange.
  ///
  /// In en, this message translates to:
  /// **'Change apps'**
  String get pickIosChange;

  /// No description provided for @pickIosSummary.
  ///
  /// In en, this message translates to:
  /// **'{apps, plural, =1{1 app} other{{apps} apps}} · {categories, plural, =1{1 category} other{{categories} categories}}'**
  String pickIosSummary(int apps, int categories);

  /// No description provided for @keepRunningAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow background running'**
  String get keepRunningAllow;

  /// No description provided for @keepRunningAllowed.
  ///
  /// In en, this message translates to:
  /// **'Background running is allowed'**
  String get keepRunningAllowed;

  /// No description provided for @keepRunningOpenAutostart.
  ///
  /// In en, this message translates to:
  /// **'Open autostart settings'**
  String get keepRunningOpenAutostart;

  /// No description provided for @keepRunningXiaomi.
  ///
  /// In en, this message translates to:
  /// **'Settings › Apps › Unloud › Other permissions › turn on Display pop-up windows while running in the background. Then turn on Autostart, and set Battery saver to No restrictions.'**
  String get keepRunningXiaomi;

  /// No description provided for @keepRunningOppo.
  ///
  /// In en, this message translates to:
  /// **'Settings › Apps › Unloud › turn on Allow auto launch, Allow background activity and Floating windows.'**
  String get keepRunningOppo;

  /// No description provided for @keepRunningVivo.
  ///
  /// In en, this message translates to:
  /// **'Settings › Apps › Unloud › Permissions › turn on Display pop-up windows while running in the background. Then i Manager › Autostart manager › turn on Unloud.'**
  String get keepRunningVivo;

  /// No description provided for @keepRunningSamsung.
  ///
  /// In en, this message translates to:
  /// **'Settings › Battery › Background usage limits › Never sleeping apps › add Unloud.'**
  String get keepRunningSamsung;

  /// No description provided for @keepRunningOnePlus.
  ///
  /// In en, this message translates to:
  /// **'Settings › Battery › Battery optimisation › Unloud › Don\'t optimise. Then Settings › Apps › Unloud › turn on Auto-launch.'**
  String get keepRunningOnePlus;

  /// No description provided for @blockingOff.
  ///
  /// In en, this message translates to:
  /// **'Blocking is off: Unloud needs usage access and display over other apps.'**
  String get blockingOff;

  /// No description provided for @fixPermissions.
  ///
  /// In en, this message translates to:
  /// **'Fix'**
  String get fixPermissions;

  /// No description provided for @engineStopped.
  ///
  /// In en, this message translates to:
  /// **'Blocking stopped: your phone closed Unloud in the background.'**
  String get engineStopped;

  /// No description provided for @engineStoppedAction.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get engineStoppedAction;

  /// No description provided for @shareUrl.
  ///
  /// In en, this message translates to:
  /// **'unloud.app'**
  String get shareUrl;

  /// No description provided for @blockingCheck.
  ///
  /// In en, this message translates to:
  /// **'Blocking check'**
  String get blockingCheck;

  /// No description provided for @blockingCheckBody.
  ///
  /// In en, this message translates to:
  /// **'What Unloud sees right now. Open one of your loud apps, come back here and check again.'**
  String get blockingCheckBody;

  /// No description provided for @checkUsage.
  ///
  /// In en, this message translates to:
  /// **'Usage access'**
  String get checkUsage;

  /// No description provided for @checkOverlay.
  ///
  /// In en, this message translates to:
  /// **'Display over other apps'**
  String get checkOverlay;

  /// No description provided for @checkBattery.
  ///
  /// In en, this message translates to:
  /// **'Background running'**
  String get checkBattery;

  /// No description provided for @checkService.
  ///
  /// In en, this message translates to:
  /// **'Unloud running'**
  String get checkService;

  /// No description provided for @checkLoudApps.
  ///
  /// In en, this message translates to:
  /// **'Blocked apps'**
  String get checkLoudApps;

  /// No description provided for @checkLastApp.
  ///
  /// In en, this message translates to:
  /// **'Last app seen'**
  String get checkLastApp;

  /// No description provided for @checkLastBlock.
  ///
  /// In en, this message translates to:
  /// **'Last pause screen'**
  String get checkLastBlock;

  /// No description provided for @checkOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get checkOn;

  /// No description provided for @checkOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get checkOff;

  /// No description provided for @checkNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get checkNever;

  /// No description provided for @checkStart.
  ///
  /// In en, this message translates to:
  /// **'Start Unloud'**
  String get checkStart;

  /// No description provided for @checkRefresh.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get checkRefresh;

  /// No description provided for @checkShownActivity.
  ///
  /// In en, this message translates to:
  /// **'{time}, shown'**
  String checkShownActivity(String time);

  /// No description provided for @checkShownOverlay.
  ///
  /// In en, this message translates to:
  /// **'{time}, shown over the app'**
  String checkShownOverlay(String time);

  /// No description provided for @checkShownFailed.
  ///
  /// In en, this message translates to:
  /// **'{time}, the phone stopped it'**
  String checkShownFailed(String time);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
