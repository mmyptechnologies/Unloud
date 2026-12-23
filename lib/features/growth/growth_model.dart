import 'package:flutter/foundation.dart';

/// Converts daily reclaimed/saved minutes into tangible life outcomes.
@immutable
class TimeReclaimedStats {
  const TimeReclaimedStats({
    required this.dailyMinutesSaved,
    required this.weeklyHours,
    required this.monthlyHours,
    required this.yearlyHours,
    required this.weeklyDays,
    required this.monthlyDays,
    required this.yearlyDays,
    required this.yearlyWorkouts,
    required this.yearlyBooks,
    required this.yearlyCourses,
  });

  factory TimeReclaimedStats.fromDailyMinutes(int dailyMinutes) {
    final safeMins = dailyMinutes.clamp(0, 1440);
    final weeklyHours = (safeMins * 7) / 60.0;
    final monthlyHours = (safeMins * 30) / 60.0;
    final yearlyHours = (safeMins * 365) / 60.0;
    return TimeReclaimedStats(
      dailyMinutesSaved: safeMins,
      weeklyHours: weeklyHours,
      monthlyHours: monthlyHours,
      yearlyHours: yearlyHours,
      weeklyDays: weeklyHours / 24.0,
      monthlyDays: monthlyHours / 24.0,
      yearlyDays: yearlyHours / 24.0,
      yearlyWorkouts: (yearlyHours / 0.75).floor(),
      yearlyBooks: (yearlyHours / 6.0).floor(),
      yearlyCourses: (yearlyHours / 20.0).floor(),
    );
  }

  final int dailyMinutesSaved;
  final double weeklyHours;
  final double monthlyHours;
  final double yearlyHours;
  final double weeklyDays;
  final double monthlyDays;
  final double yearlyDays;

  /// At ~45 min per workout.
  final int yearlyWorkouts;

  /// At ~6 hrs per non-fiction book.
  final int yearlyBooks;

  /// At ~20 hrs per serious online course.
  final int yearlyCourses;
}

/// Default inspirational projection shown during onboarding before user data
/// accumulates (2 hours/day reclaimed = 730 hours/year).
const defaultReclaimedDailyMinutes = 120;

const coreVisionMessage =
    "Don't just go quiet. Use that time to build a better version of yourself.";

String formatDaysCompact(double days) {
  if (days >= 10) return '${days.round()} days';
  if (days >= 1) return '${days.toStringAsFixed(1)} days';
  final hours = (days * 24).round();
  return '${hours}h';
}
