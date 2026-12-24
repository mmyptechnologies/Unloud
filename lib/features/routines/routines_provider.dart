import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/analytics.dart';
import '../../data/device.dart';

enum RoutineKind {
  workout('Workout'),
  study('Study');

  const RoutineKind(this.label);
  final String label;
}

enum RoutineStatus { pending, completed, missed }

@immutable
class RoutineReminder {
  const RoutineReminder({
    required this.id,
    required this.kind,
    required this.title,
    required this.minutesFromMidnight,
    required this.durationMinutes,
    required this.days,
    required this.enabled,
    this.completedCount = 0,
    this.missedCount = 0,
    this.todayStatus = RoutineStatus.pending,
    this.snoozedUntilMinutes,
    this.lastUpdatedDay,
  });

  factory RoutineReminder.fromJson(Map<String, dynamic> j) => RoutineReminder(
        id: j['id'] as String,
        kind: (j['kind'] as String) == 'workout'
            ? RoutineKind.workout
            : RoutineKind.study,
        title: j['title'] as String,
        minutesFromMidnight: j['minutesFromMidnight'] as int,
        durationMinutes: j['durationMinutes'] as int? ?? 45,
        days: Set<int>.from(j['days'] as List? ?? const [1, 2, 3, 4, 5]),
        enabled: j['enabled'] as bool? ?? true,
        completedCount: j['completedCount'] as int? ?? 0,
        missedCount: j['missedCount'] as int? ?? 0,
        todayStatus: RoutineStatus.values.firstWhere(
          (s) => s.name == j['todayStatus'],
          orElse: () => RoutineStatus.pending,
        ),
        snoozedUntilMinutes: j['snoozedUntilMinutes'] as int?,
        lastUpdatedDay: j['lastUpdatedDay'] as String?,
      );

  final String id;
  final RoutineKind kind;
  final String title;
  final int minutesFromMidnight;
  final int durationMinutes;

  /// ISO weekdays: 1 = Mon ... 7 = Sun
  final Set<int> days;
  final bool enabled;
  final int completedCount;
  final int missedCount;
  final RoutineStatus todayStatus;
  final int? snoozedUntilMinutes;
  final String? lastUpdatedDay;

  String get coachMessage => switch (kind) {
        RoutineKind.workout =>
          'Show up for your body today — even 20 focused minutes builds discipline.',
        RoutineKind.study =>
          'Lock in without distractions. One solid session moves your future forward.',
      };

  RoutineReminder copyWith({
    String? title,
    int? minutesFromMidnight,
    int? durationMinutes,
    Set<int>? days,
    bool? enabled,
    int? completedCount,
    int? missedCount,
    RoutineStatus? todayStatus,
    int? snoozedUntilMinutes,
    bool clearSnooze = false,
    String? lastUpdatedDay,
  }) =>
      RoutineReminder(
        id: id,
        kind: kind,
        title: title ?? this.title,
        minutesFromMidnight: minutesFromMidnight ?? this.minutesFromMidnight,
        durationMinutes: durationMinutes ?? this.durationMinutes,
        days: days ?? this.days,
        enabled: enabled ?? this.enabled,
        completedCount: completedCount ?? this.completedCount,
        missedCount: missedCount ?? this.missedCount,
        todayStatus: todayStatus ?? this.todayStatus,
        snoozedUntilMinutes: clearSnooze
            ? null
            : (snoozedUntilMinutes ?? this.snoozedUntilMinutes),
        lastUpdatedDay: lastUpdatedDay ?? this.lastUpdatedDay,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'title': title,
        'minutesFromMidnight': minutesFromMidnight,
        'durationMinutes': durationMinutes,
        'days': days.toList(),
        'enabled': enabled,
        'completedCount': completedCount,
        'missedCount': missedCount,
        'todayStatus': todayStatus.name,
        'snoozedUntilMinutes': snoozedUntilMinutes,
        'lastUpdatedDay': lastUpdatedDay,
      };
}

const defaultRoutines = <RoutineReminder>[
  RoutineReminder(
    id: 'workout_morning',
    kind: RoutineKind.workout,
    title: 'Morning workout',
    minutesFromMidnight: 7 * 60,
    durationMinutes: 45,
    days: {1, 2, 3, 4, 5, 6},
    enabled: true,
  ),
  RoutineReminder(
    id: 'study_focus',
    kind: RoutineKind.study,
    title: 'Deep study session',
    minutesFromMidnight: 18 * 60 + 30,
    durationMinutes: 90,
    days: {1, 2, 3, 4, 5},
    enabled: true,
  ),
];

String _dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class RoutinesNotifier extends Notifier<List<RoutineReminder>> {
  static const _prefKey = 'routines_json';

  @override
  List<RoutineReminder> build() {
    final raw = ref.read(prefsProvider)?.getString(_prefKey);
    if (raw == null) return defaultRoutines;
    try {
      final list = jsonDecode(raw) as List;
      final today = _dayKey(DateTime.now());
      return list.map((e) {
        final r = RoutineReminder.fromJson(e as Map<String, dynamic>);
        if (r.lastUpdatedDay != today) {
          return r.copyWith(
            todayStatus: RoutineStatus.pending,
            clearSnooze: true,
          );
        }
        return r;
      }).toList();
    } on Object {
      return defaultRoutines;
    }
  }

  void addRoutine(RoutineReminder reminder) {
    state = [...state, reminder];
    _save();
  }

  void toggleEnabled(String id, bool enabled) {
    state = [
      for (final r in state)
        if (r.id == id) r.copyWith(enabled: enabled) else r,
    ];
    _save();
  }

  void snooze(String id, {int minutes = 10, DateTime? now}) {
    final base = now ?? DateTime.now();
    final snoozeTo = (base.hour * 60 + base.minute + minutes) % 1440;
    state = [
      for (final r in state)
        if (r.id == id) r.copyWith(snoozedUntilMinutes: snoozeTo) else r,
    ];
    _save();
  }

  void markCompleted(String id, {DateTime? now}) {
    final today = _dayKey(now ?? DateTime.now());
    state = [
      for (final r in state)
        if (r.id == id)
          r.copyWith(
            todayStatus: RoutineStatus.completed,
            completedCount: r.completedCount +
                (r.todayStatus == RoutineStatus.completed ? 0 : 1),
            clearSnooze: true,
            lastUpdatedDay: today,
          )
        else
          r,
    ];
    Analytics.log('routine_completed', {'id': id});
    _save();
  }

  void markMissed(String id, {DateTime? now}) {
    final today = _dayKey(now ?? DateTime.now());
    state = [
      for (final r in state)
        if (r.id == id)
          r.copyWith(
            todayStatus: RoutineStatus.missed,
            missedCount:
                r.missedCount + (r.todayStatus == RoutineStatus.missed ? 0 : 1),
            clearSnooze: true,
            lastUpdatedDay: today,
          )
        else
          r,
    ];
    Analytics.log('routine_missed', {'id': id});
    _save();
  }

  void _save() {
    ref
        .read(prefsProvider)
        ?.setString(_prefKey, jsonEncode(state.map((r) => r.toJson()).toList()));
  }
}

final routinesProvider =
    NotifierProvider<RoutinesNotifier, List<RoutineReminder>>(
  RoutinesNotifier.new,
);
