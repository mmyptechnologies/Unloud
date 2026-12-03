import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/today/noise_score.dart';
import 'fake_data.dart';
import 'models.dart';

/// Clock, overridable in tests and screenshots.
final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);

/// Launchable apps sorted by 7-day average usage (fake until M2).
final installedAppsProvider = Provider<List<AppInfo>>((_) {
  final apps = [...FakeData.apps];
  apps.sort((a, b) => b.avgMinutesPerDay.compareTo(a.avgMinutesPerDay));
  return apps;
});

/// The user's rules. In memory for M1; M2 persists them through saveRules.
class RulesNotifier extends Notifier<Rules> {
  @override
  Rules build() => FakeData.rules;

  void setLoudApps(Iterable<String> packages) {
    final apps = packages.toList();
    final limits = {
      for (final p in apps)
        p:
            state.limits[p] ??
            switch (p) {
              'com.instagram.android' => 45,
              'com.google.android.youtube' => 30,
              _ => 15,
            },
    };
    state = state.copyWith(loudApps: apps, limits: limits);
  }

  void setLimit(String package, int minutes) =>
      state = state.copyWith(limits: {...state.limits, package: minutes});

  void setStrict(bool strict) => state = state.copyWith(strict: strict);

  void upsertRule(QuietHoursRule rule) {
    final list = [...state.quietHours];
    final i = list.indexWhere((r) => r.id == rule.id);
    i < 0 ? list.add(rule) : list[i] = rule;
    state = state.copyWith(quietHours: list);
  }

  void toggleRule(String id, bool enabled) {
    state = state.copyWith(
      quietHours: [
        for (final r in state.quietHours)
          r.id == id ? r.copyWith(enabled: enabled) : r,
      ],
    );
  }

  void deleteRule(String id) => state = state.copyWith(
    quietHours: state.quietHours.where((r) => r.id != id).toList(),
  );
}

final rulesProvider = NotifierProvider<RulesNotifier, Rules>(RulesNotifier.new);

final todayStatsProvider = Provider<TodayStats>((_) => FakeData.today);

final noiseProvider = Provider<NoiseResult>((ref) {
  final now = ref.watch(clockProvider)();
  final rules = ref.watch(rulesProvider);
  return computeNoise(
    intervals: FakeData.intervals(now),
    dailyLimitsMinutes: {
      for (final p in rules.loudApps)
        if (rules.limits[p] != null) p: rules.limits[p]!,
    },
    now: now,
  );
});

final plansProvider = Provider<List<Plan>>((_) => FakeData.plans);

/// Selection on the pick-apps screen: top 3 social/video apps preselected.
class PickedAppsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final apps = ref.read(installedAppsProvider);
    return apps
        .where((a) => FakeData.socialPackages.contains(a.package))
        .take(3)
        .map((a) => a.package)
        .toSet();
  }

  void toggle(String package) => state = state.contains(package)
      ? ({...state}..remove(package))
      : {...state, package};
}

final pickedAppsProvider = NotifierProvider<PickedAppsNotifier, Set<String>>(
  PickedAppsNotifier.new,
);

class FocusSession {
  const FocusSession({
    required this.label,
    required this.minutes,
    required this.strict,
    required this.startedAt,
  });

  final String label;
  final int minutes;
  final bool strict;
  final DateTime startedAt;

  DateTime get endsAt => startedAt.add(Duration(minutes: minutes));
}

/// Running focus session. In memory for M1; M2/M4 use startFocus/endFocus.
class FocusNotifier extends Notifier<FocusSession?> {
  @override
  FocusSession? build() => null;

  void start({
    required String label,
    required int minutes,
    required bool strict,
    DateTime? startedAt,
  }) {
    state = FocusSession(
      label: label,
      minutes: minutes,
      strict: strict,
      startedAt: startedAt ?? ref.read(clockProvider)(),
    );
  }

  void end() => state = null;
}

final focusProvider = NotifierProvider<FocusNotifier, FocusSession?>(
  FocusNotifier.new,
);
