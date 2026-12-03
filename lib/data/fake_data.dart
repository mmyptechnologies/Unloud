// Fake data for M1. Matches the numbers in design/screens so screens can be
// compared side by side. Replaced by the blocker channel (M2) and the
// billing layer (M7).
import '../features/today/noise_score.dart';
import 'models.dart';

abstract final class FakeData {
  static const apps = <AppInfo>[
    AppInfo(
      package: 'com.instagram.android',
      label: 'Instagram',
      avgMinutesPerDay: 124,
    ),
    AppInfo(
      package: 'com.google.android.youtube',
      label: 'YouTube',
      avgMinutesPerDay: 78,
    ),
    AppInfo(package: 'com.whatsapp', label: 'WhatsApp', avgMinutesPerDay: 54),
    AppInfo(package: 'com.twitter.android', label: 'X', avgMinutesPerDay: 29),
    AppInfo(
      package: 'com.snapchat.android',
      label: 'Snapchat',
      avgMinutesPerDay: 26,
    ),
    AppInfo(
      package: 'com.reddit.frontpage',
      label: 'Reddit',
      avgMinutesPerDay: 18,
    ),
    AppInfo(
      package: 'com.facebook.katana',
      label: 'Facebook',
      avgMinutesPerDay: 12,
    ),
  ];

  /// Social/video apps eligible for pre-selection in onboarding.
  static const socialPackages = {
    'com.instagram.android',
    'com.google.android.youtube',
    'com.twitter.android',
    'com.snapchat.android',
    'com.reddit.frontpage',
    'com.facebook.katana',
  };

  static String labelOf(String package) => apps
      .firstWhere(
        (a) => a.package == package,
        orElse: () =>
            AppInfo(package: package, label: package, avgMinutesPerDay: 0),
      )
      .label;

  static const rules = Rules(
    loudApps: [
      'com.instagram.android',
      'com.google.android.youtube',
      'com.twitter.android',
    ],
    limits: {
      'com.instagram.android': 45,
      'com.google.android.youtube': 30,
      'com.twitter.android': 15,
    },
    quietHours: [
      QuietHoursRule(
        id: 'bed',
        name: 'Bedtime',
        start: 23 * 60,
        end: 7 * 60,
        days: {1, 2, 3, 4, 5, 6, 7},
        enabled: true,
      ),
      QuietHoursRule(
        id: 'mornings',
        name: 'Mornings',
        start: 7 * 60,
        end: 9 * 60,
        days: {1, 2, 3, 4, 5, 6},
        enabled: true,
      ),
      QuietHoursRule(
        id: 'work',
        name: 'Work',
        start: 10 * 60,
        end: 13 * 60,
        days: {1, 2, 3, 4, 5},
        enabled: false,
      ),
    ],
    strict: true,
  );

  static const today = TodayStats(
    loudMinutes: 72,
    pickups: 38,
    perApp: {
      'com.instagram.android': 42,
      'com.google.android.youtube': 21,
      'com.twitter.android': 9,
    },
    blockedOpens: 11,
    streakDays: 12,
  );

  /// Loud-app foreground intervals today, relative to [now]: mostly hours
  /// ago, so the ring reads "Calm" like the design.
  static List<UsageInterval> intervals(DateTime now) {
    UsageInterval i(String p, int agoStartMin, int lengthMin) {
      final start = now.subtract(Duration(minutes: agoStartMin));
      return UsageInterval(p, start, start.add(Duration(minutes: lengthMin)));
    }

    return [
      i('com.instagram.android', 300, 20),
      i('com.google.android.youtube', 250, 21),
      i('com.instagram.android', 120, 14),
      i('com.twitter.android', 75, 9),
      i('com.instagram.android', 30, 8),
    ];
  }

  /// Last 7 days ending today (oldest first), minutes of loud time.
  static const week = [96, 88, 74, 58, 49, 41, 72];
  static const previousWeekTotal = 608;

  /// Last 30 days ending today.
  static const month = [
    130, 118, 124, 101, 96, 112, 140, 98, 92, 105, //
    88, 97, 120, 84, 79, 91, 76, 102, 80, 69, //
    74, 66, 96, 88, 74, 58, 49, 41, 60, 72,
  ];
  static const previousMonthTotal = 3120;

  static const plans = [
    Plan(id: 'yearly', price: '₹499', perMonth: '₹42', hasTrial: true),
    Plan(id: 'monthly', price: '₹99', perMonth: null, hasTrial: false),
  ];

  static ShieldContext shield(BlockReason reason, DateTime now) {
    return switch (reason) {
      BlockReason.limit => ShieldContext(
        package: 'com.instagram.android',
        label: 'Instagram',
        reason: reason,
        usedMin: 45,
        limitMin: 45,
        until: DateTime(now.year, now.month, now.day + 1),
        unlocksLeft: 2,
        maxUnlocks: 3,
        strict: false,
      ),
      BlockReason.quietHours => ShieldContext(
        package: 'com.instagram.android',
        label: 'Instagram',
        reason: reason,
        usedMin: 20,
        limitMin: 45,
        until: DateTime(now.year, now.month, now.day + 1, 7),
        unlocksLeft: 3,
        maxUnlocks: 3,
        strict: true,
      ),
      BlockReason.focus => ShieldContext(
        package: 'com.google.android.youtube',
        label: 'YouTube',
        reason: reason,
        usedMin: 21,
        limitMin: 30,
        until: now.add(const Duration(minutes: 24)),
        unlocksLeft: 0,
        maxUnlocks: 3,
        strict: false,
      ),
    };
  }
}
