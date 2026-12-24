import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/analytics.dart';
import '../../data/device.dart';

enum ChallengeCategory {
  fitness('Fitness'),
  study('Study'),
  productivity('Productivity'),
  habits('Healthy habits');

  const ChallengeCategory(this.label);
  final String label;
}

@immutable
class DailyChallenge {
  const DailyChallenge({
    required this.id,
    required this.category,
    required this.title,
    required this.subtitle,
    required this.xp,
    this.unlockLevel = 1,
  });

  final String id;
  final ChallengeCategory category;
  final String title;
  final String subtitle;
  final int xp;
  final int unlockLevel;
}

@immutable
class AchievementBadge {
  const AchievementBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.unlocked,
  });

  final String id;
  final String title;
  final String description;
  final bool unlocked;
}

const allDailyChallenges = <DailyChallenge>[
  // Level 1 — immediately available
  DailyChallenge(
    id: 'fit_pushups',
    category: ChallengeCategory.fitness,
    title: 'Complete 30 push-ups',
    subtitle: 'Split into sets if needed — just finish all 30.',
    xp: 35,
  ),
  DailyChallenge(
    id: 'study_concept',
    category: ChallengeCategory.study,
    title: 'Learn something new',
    subtitle: 'Spend 30 focused minutes on a valuable skill.',
    xp: 35,
  ),
  DailyChallenge(
    id: 'prod_read10',
    category: ChallengeCategory.productivity,
    title: 'Read 10 pages',
    subtitle: 'Physical book or e-reader — no social feeds.',
    xp: 30,
  ),
  DailyChallenge(
    id: 'habit_morning',
    category: ChallengeCategory.habits,
    title: 'No doomscroll morning',
    subtitle: 'Stay off distracting apps for your first hour awake.',
    xp: 40,
  ),
  // Level 2 unlocks
  DailyChallenge(
    id: 'fit_gym45',
    category: ChallengeCategory.fitness,
    title: '45-minute workout',
    subtitle: 'Gym, calisthenics, or brisk outdoor training.',
    xp: 60,
    unlockLevel: 2,
  ),
  DailyChallenge(
    id: 'study_chapter',
    category: ChallengeCategory.study,
    title: 'Complete one chapter',
    subtitle: 'Finish and summarize key takeaways in 3 lines.',
    xp: 55,
    unlockLevel: 2,
  ),
  DailyChallenge(
    id: 'prod_task',
    category: ChallengeCategory.productivity,
    title: 'Clear 1 pending task',
    subtitle: 'Finish the important task you have been postponing.',
    xp: 50,
    unlockLevel: 2,
  ),
  DailyChallenge(
    id: 'habit_meditate',
    category: ChallengeCategory.habits,
    title: '10-minute meditation',
    subtitle: 'Reset your focus before checking notifications.',
    xp: 35,
    unlockLevel: 2,
  ),
  // Level 3 unlocks
  DailyChallenge(
    id: 'fit_run5k',
    category: ChallengeCategory.fitness,
    title: 'Run or walk 5 km',
    subtitle: 'Move your body outside with no screen scrolling.',
    xp: 75,
    unlockLevel: 3,
  ),
  DailyChallenge(
    id: 'study_2h',
    category: ChallengeCategory.study,
    title: 'Study for 2 deep hours',
    subtitle: 'Go quiet on Unloud and lock in for a full block.',
    xp: 80,
    unlockLevel: 3,
  ),
  DailyChallenge(
    id: 'prod_early',
    category: ChallengeCategory.productivity,
    title: 'Wake up early',
    subtitle: 'Start your day before the noise begins.',
    xp: 50,
    unlockLevel: 3,
  ),
  DailyChallenge(
    id: 'habit_routine',
    category: ChallengeCategory.habits,
    title: 'Screen-free wind-down',
    subtitle: 'Put your phone away 45 min before bed.',
    xp: 45,
    unlockLevel: 3,
  ),
];

@immutable
class GrowthState {
  const GrowthState({
    this.xp = 0,
    this.streakDays = 0,
    this.totalCompleted = 0,
    this.completedToday = const {},
    this.lastActiveDay,
  });

  factory GrowthState.fromJson(Map<String, dynamic> json) => GrowthState(
        xp: json['xp'] as int? ?? 0,
        streakDays: json['streakDays'] as int? ?? 0,
        totalCompleted: json['totalCompleted'] as int? ?? 0,
        completedToday: Set<String>.from(
          json['completedToday'] as List? ?? const [],
        ),
        lastActiveDay: json['lastActiveDay'] as String?,
      );

  final int xp;
  final int streakDays;
  final int totalCompleted;
  final Set<String> completedToday;
  final String? lastActiveDay;

  /// Every 150 XP advances one level.
  int get level => (xp ~/ 150) + 1;
  int get xpInCurrentLevel => xp % 150;
  double get levelProgress => xpInCurrentLevel / 150.0;

  String get levelTitle => switch (level) {
        1 => 'Starter',
        2 => 'Builder',
        3 => 'Focused',
        4 => 'Disciplined',
        5 => 'Unstoppable',
        _ => 'Monk Mode',
      };

  List<DailyChallenge> get unlockedChallenges =>
      allDailyChallenges.where((c) => c.unlockLevel <= level).toList();

  List<DailyChallenge> get lockedChallenges =>
      allDailyChallenges.where((c) => c.unlockLevel > level).toList();

  List<AchievementBadge> get badges => [
        AchievementBadge(
          id: 'first_win',
          title: 'First Win',
          description: 'Complete your first daily challenge',
          unlocked: totalCompleted >= 1,
        ),
        AchievementBadge(
          id: 'streak_3',
          title: '3-Day Spark',
          description: 'Keep a 3-day challenge streak',
          unlocked: streakDays >= 3,
        ),
        AchievementBadge(
          id: 'streak_7',
          title: 'Week of Discipline',
          description: 'Hit a 7-day consistency streak',
          unlocked: streakDays >= 7,
        ),
        AchievementBadge(
          id: 'level_2',
          title: 'Level 2 Builder',
          description: 'Earn 150 XP to unlock new challenges',
          unlocked: level >= 2,
        ),
        AchievementBadge(
          id: 'ten_done',
          title: 'Momentum Maker',
          description: 'Complete 10 challenges total',
          unlocked: totalCompleted >= 10,
        ),
      ];

  Map<String, dynamic> toJson() => {
        'xp': xp,
        'streakDays': streakDays,
        'totalCompleted': totalCompleted,
        'completedToday': completedToday.toList(),
        'lastActiveDay': lastActiveDay,
      };
}

String _dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class GrowthNotifier extends Notifier<GrowthState> {
  static const _prefKey = 'growth_state_json';

  @override
  GrowthState build() {
    final prefs = ref.read(prefsProvider);
    final raw = prefs?.getString(_prefKey);
    if (raw == null) return const GrowthState();
    try {
      final parsed =
          GrowthState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      final today = _dayKey(DateTime.now());
      if (parsed.lastActiveDay != today) {
        return GrowthState(
          xp: parsed.xp,
          streakDays: parsed.streakDays,
          totalCompleted: parsed.totalCompleted,
          completedToday: const {},
          lastActiveDay: parsed.lastActiveDay,
        );
      }
      return parsed;
    } on Object {
      return const GrowthState();
    }
  }

  void toggleChallenge(DailyChallenge challenge, {DateTime? now}) {
    final clock = now ?? DateTime.now();
    final today = _dayKey(clock);
    final yesterday = _dayKey(clock.subtract(const Duration(days: 1)));

    final isNewDay = state.lastActiveDay != null && state.lastActiveDay != today;
    final currentCompleted = isNewDay ? <String>{} : state.completedToday;
    final alreadyDone = currentCompleted.contains(challenge.id);
    if (alreadyDone) {
      final nextSet = {...currentCompleted}..remove(challenge.id);
      state = GrowthState(
        xp: (state.xp - challenge.xp).clamp(0, 1 << 30),
        streakDays: state.streakDays,
        totalCompleted: (state.totalCompleted - 1).clamp(0, 1 << 30),
        completedToday: nextSet,
        lastActiveDay: state.lastActiveDay,
      );
    } else {
      final isFirstToday = state.lastActiveDay != today;
      final nextStreak = isFirstToday
          ? (state.lastActiveDay == yesterday ? state.streakDays + 1 : 1)
          : state.streakDays;
      final nextSet = {...currentCompleted, challenge.id};
      state = GrowthState(
        xp: state.xp + challenge.xp,
        streakDays: nextStreak,
        totalCompleted: state.totalCompleted + 1,
        completedToday: nextSet,
        lastActiveDay: today,
      );
      Analytics.log('challenge_completed', {
        'category': challenge.category.name,
        'xp': challenge.xp,
      });
    }
    _save();
  }

  void _save() {
    ref.read(prefsProvider)?.setString(_prefKey, jsonEncode(state.toJson()));
  }
}

final growthProvider =
    NotifierProvider<GrowthNotifier, GrowthState>(GrowthNotifier.new);
