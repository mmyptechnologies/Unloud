/// Plain data types shared by screens. Fake values come from fake_data.dart
/// until the native channel (M2) and Firebase (M6/M7) provide real ones.
library;

class AppInfo {
  const AppInfo({
    required this.package,
    required this.label,
    required this.avgMinutesPerDay,
  });

  final String package;
  final String label;
  final int avgMinutesPerDay;
}

class QuietHoursRule {
  const QuietHoursRule({
    required this.id,
    required this.name,
    required this.start,
    required this.end,
    required this.days,
    required this.enabled,
  });

  final String id;
  final String name;

  /// Minutes since midnight. `end < start` means the window crosses midnight.
  final int start;
  final int end;

  /// ISO weekdays, 1 = Monday … 7 = Sunday.
  final Set<int> days;
  final bool enabled;

  QuietHoursRule copyWith({
    String? name,
    int? start,
    int? end,
    Set<int>? days,
    bool? enabled,
  }) => QuietHoursRule(
    id: id,
    name: name ?? this.name,
    start: start ?? this.start,
    end: end ?? this.end,
    days: days ?? this.days,
    enabled: enabled ?? this.enabled,
  );
}

/// Quiet-hours rules created at onboarding (docs/01-product-spec.md).
const defaultQuietHours = [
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
];

/// Default daily limit: 45 min Instagram, 30 YouTube, 15 anything else.
int defaultLimitFor(String package) => switch (package) {
  'com.instagram.android' => 45,
  'com.google.android.youtube' => 30,
  _ => 15,
};

class Rules {
  const Rules({
    required this.loudApps,
    required this.limits,
    required this.quietHours,
    required this.strict,
    this.maxUnlocksPerDay = 3,
  });

  final List<String> loudApps;
  final Map<String, int> limits;
  final List<QuietHoursRule> quietHours;
  final bool strict;
  final int maxUnlocksPerDay;

  int get budgetMinutes =>
      limits.isEmpty ? 60 : limits.values.fold(0, (a, b) => a + b);

  Rules copyWith({
    List<String>? loudApps,
    Map<String, int>? limits,
    List<QuietHoursRule>? quietHours,
    bool? strict,
  }) => Rules(
    loudApps: loudApps ?? this.loudApps,
    limits: limits ?? this.limits,
    quietHours: quietHours ?? this.quietHours,
    strict: strict ?? this.strict,
    maxUnlocksPerDay: maxUnlocksPerDay,
  );
}

class TodayStats {
  const TodayStats({
    required this.loudMinutes,
    required this.pickups,
    required this.perApp,
    required this.blockedOpens,
    required this.streakDays,
  });

  final int loudMinutes;
  final int pickups;
  final Map<String, int> perApp;
  final int blockedOpens;
  final int streakDays;
}

enum BlockReason { limit, quietHours, focus }

class ShieldContext {
  const ShieldContext({
    required this.package,
    required this.label,
    required this.reason,
    required this.usedMin,
    required this.limitMin,
    required this.until,
    required this.unlocksLeft,
    required this.maxUnlocks,
    required this.strict,
  });

  final String package;
  final String label;
  final BlockReason reason;
  final int usedMin;
  final int limitMin;
  final DateTime until;
  final int unlocksLeft;
  final int maxUnlocks;
  final bool strict;
}

class Plan {
  const Plan({
    required this.id,
    required this.price,
    required this.perMonth,
    required this.hasTrial,
  });

  final String id; // yearly | monthly
  final String price; // formatted by the store, e.g. ₹499
  final String? perMonth; // ₹42, yearly only
  final bool hasTrial;
}
