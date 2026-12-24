import 'package:flutter/foundation.dart';

/// Real-data-only savings calculator for the Screen-Time Analysis dashboard.
@immutable
class SavingsProjection {
  const SavingsProjection({
    required this.dailyReductionMinutes,
    required this.weeklyHoursSaved,
    required this.yearlyHoursSaved,
    required this.yearlyDaysSaved,
    required this.yearlyWorkouts,
    required this.yearlyBooks,
    required this.yearlyCourses,
  });

  factory SavingsProjection.fromReduction(int dailyReductionMinutes) {
    final mins = dailyReductionMinutes.clamp(0, 720);
    final weekly = (mins * 7) / 60.0;
    final yearly = (mins * 365) / 60.0;
    return SavingsProjection(
      dailyReductionMinutes: mins,
      weeklyHoursSaved: weekly,
      yearlyHoursSaved: yearly,
      yearlyDaysSaved: yearly / 24.0,
      yearlyWorkouts: (yearly / 0.75).floor(),
      yearlyBooks: (yearly / 6.0).floor(),
      yearlyCourses: (yearly / 20.0).floor(),
    );
  }

  final int dailyReductionMinutes;
  final double weeklyHoursSaved;
  final double yearlyHoursSaved;
  final double yearlyDaysSaved;
  final int yearlyWorkouts;
  final int yearlyBooks;
  final int yearlyCourses;
}

/// Builds an honest motivational insight from actual daily screen-time minutes.
/// Returns a prompt to grant access when [actualDailyMinutes] is null or zero.
String buildScreenTimeInsight({
  required int? actualDailyMinutes,
  required int reductionMinutes,
}) {
  if (actualDailyMinutes == null) {
    return 'Grant screen-time access to see your real daily usage and personalized savings.';
  }
  if (actualDailyMinutes <= 0) {
    return 'No distracting app usage recorded yet today. Keep your focus streak going.';
  }
  final hours = actualDailyMinutes / 60.0;
  final proj = SavingsProjection.fromReduction(reductionMinutes);
  final hoursLabel = hours >= 1
      ? '${hours.toStringAsFixed(1)} hours'
      : '$actualDailyMinutes minutes';
  return 'You spent $hoursLabel today. Reducing that by ${reductionMinutes}m/day gives you ${proj.yearlyHoursSaved.round()} extra hours every year (~${proj.yearlyDaysSaved.round()} full days).';
}
