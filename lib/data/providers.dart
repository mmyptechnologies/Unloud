import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/onboarding_state.dart';
import '../core/platform/blocker_channel.dart';
import '../core/platform/blocker_provider.dart';
import '../features/today/noise_score.dart';
import 'device.dart';
import 'entitlement_service.dart';
import 'fake_data.dart';
import 'models.dart';
import 'rules_json.dart';

/// Clock, overridable in tests and screenshots.
final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);

/// Verified Pro entitlement from Firestore (`users/{uid}.pro`), or `true` in
/// fake/test mode when `deviceDataProvider` is false.
final proProvider = Provider<bool>((ref) {
  if (!ref.watch(deviceDataProvider)) return true;
  return ref.watch(entitlementProvider).value?.pro ?? false;
});

// ---------------------------------------------------------------------------
// Installed apps and their names

/// Launchable apps sorted by 7-day average usage. On iPhone, Apple's picker
/// replaces this list, so it stays empty there.
class InstalledAppsNotifier extends AsyncNotifier<List<AppInfo>> {
  @override
  Future<List<AppInfo>> build() async {
    if (!ref.watch(deviceDataProvider)) {
      return [...FakeData.apps]
        ..sort((a, b) => b.avgMinutesPerDay.compareTo(a.avgMinutesPerDay));
    }
    if (ref.watch(isIosProvider)) return const [];
    final apps = await ref.read(blockerChannelProvider).launchableApps();
    ref.read(appLabelsProvider.notifier).remember(apps);
    return apps;
  }

  Future<void> reload() async => ref.invalidateSelf();
}

final installedAppsProvider =
    AsyncNotifierProvider<InstalledAppsNotifier, List<AppInfo>>(
      InstalledAppsNotifier.new,
    );

/// Package → label, saved on the phone so names show even before the app
/// list loads (and for apps the list no longer has).
class AppLabelsNotifier extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() {
    final raw = ref.read(prefsProvider)?.getString(PrefKeys.appLabels);
    if (raw == null) return {for (final a in FakeData.apps) a.package: a.label};
    try {
      return Map<String, String>.from(jsonDecode(raw) as Map);
    } on Object {
      return {};
    }
  }

  void remember(List<AppInfo> apps) {
    final next = {...state, for (final a in apps) a.package: a.label};
    state = next;
    ref.read(prefsProvider)?.setString(PrefKeys.appLabels, jsonEncode(next));
  }
}

final appLabelsProvider =
    NotifierProvider<AppLabelsNotifier, Map<String, String>>(
      AppLabelsNotifier.new,
    );

/// Display name for a package.
final appLabelProvider = Provider.family<String, String>(
  (ref, package) => ref.watch(appLabelsProvider)[package] ?? package,
);

// ---------------------------------------------------------------------------
// Rules

/// The user's rules. Saved on the phone and sent to the native engine on
/// every change.
class RulesNotifier extends Notifier<Rules> {
  @override
  Rules build() {
    final device = ref.watch(deviceDataProvider);
    final saved = rulesFromJson(
      ref.read(prefsProvider)?.getString(PrefKeys.rules),
    );
    listenSelf((_, next) => _save(next));
    return saved ??
        (device
            ? const Rules(
                loudApps: [],
                limits: {},
                quietHours: defaultQuietHours,
                strict: false,
              )
            : FakeData.rules);
  }

  void syncEntitlement() => _save(state);

  void _save(Rules r) {
    final pro = ref.read(proProvider);
    ref
        .read(prefsProvider)
        ?.setString(PrefKeys.rules, jsonEncode(rulesToJson(r, pro: pro)));
    if (ref.read(deviceDataProvider)) {
      unawaited(ref.read(blockerChannelProvider).saveRules(r, pro: pro));
    }
  }

  /// Sends the current rules to the engine again and starts it (after
  /// onboarding and on app start).
  Future<void> syncAndStart() async {
    if (!ref.read(deviceDataProvider)) return;
    final ch = ref.read(blockerChannelProvider);
    await ch.saveRules(state, pro: ref.read(proProvider));
    if (state.loudApps.isNotEmpty) await ch.startMonitor();
  }

  void setLoudApps(Iterable<String> packages) {
    final apps = packages.toList();
    final limits = {
      for (final p in apps) p: state.limits[p] ?? defaultLimitFor(p),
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

/// Keep listening even if no rules screen is mounted during checkout.
/// The subscription lives for the lifetime of the app container.
void bindBlockingEntitlement(ProviderContainer container) {
  container.listen<bool>(proProvider, (_, _) {
    if (container.read(onboardingDoneProvider)) {
      container.read(rulesProvider.notifier).syncEntitlement();
    }
  });
}

final rulesProvider = NotifierProvider<RulesNotifier, Rules>(RulesNotifier.new);

// ---------------------------------------------------------------------------
// Today

class TodayData {
  const TodayData(this.stats, this.intervals);

  final TodayStats stats;

  /// Null in fake mode: the noise ring uses fake intervals relative to now.
  final List<UsageInterval>? intervals;
}

/// Today's usage from the engine. Screens call [refresh] on resume and
/// every 60 s while visible.
class TodayNotifier extends Notifier<TodayData> {
  @override
  TodayData build() {
    if (!ref.watch(deviceDataProvider)) {
      return const TodayData(FakeData.today, null);
    }
    Future.microtask(refresh);
    return const TodayData(
      TodayStats(
        loudMinutes: 0,
        pickups: 0,
        perApp: {},
        blockedOpens: 0,
        streakDays: 0,
      ),
      [],
    );
  }

  Future<void> refresh() async {
    if (!ref.read(deviceDataProvider)) return;
    final ch = ref.read(blockerChannelProvider);
    final native = await ch.todayStats();
    if (native == null) return;
    final rules = ref.read(rulesProvider);
    final streak = await _streak(ch, rules, native.loudMinutes);
    state = TodayData(
      TodayStats(
        loudMinutes: native.loudMinutes,
        pickups: native.pickups,
        perApp: native.perApp,
        blockedOpens: native.blockedOpens,
        streakDays: streak,
      ),
      native.intervals,
    );
  }

  /// Consecutive quiet days ending yesterday (plus today while it is still
  /// quiet), counted only since Unloud was set up.
  Future<int> _streak(BlockerChannel ch, Rules rules, int todayMinutes) async {
    final since = DateTime.tryParse(
      ref.read(prefsProvider)?.getString(PrefKeys.installedOn) ?? '',
    );
    if (since == null || rules.loudApps.isEmpty) return 0;
    final days = await ch.dailyTotals(days: 30);
    return quietStreak(
      days: days,
      budget: rules.budgetMinutes,
      since: since,
      todayMinutes: todayMinutes,
      today: ref.read(clockProvider)(),
    );
  }
}

/// Pure streak rule, exposed for tests.
int quietStreak({
  required List<(DateTime, int)> days,
  required int budget,
  required DateTime since,
  required int todayMinutes,
  required DateTime today,
}) {
  final day0 = DateTime(today.year, today.month, today.day);
  final start = DateTime(since.year, since.month, since.day);
  final byDay = {
    for (final (d, m) in days) DateTime(d.year, d.month, d.day): m,
  };
  var streak = todayMinutes <= budget ? 1 : 0;
  for (
    var d = day0.subtract(const Duration(days: 1));
    !d.isBefore(start);
    d = DateTime(d.year, d.month, d.day - 1)
  ) {
    final m = byDay[d];
    if (m == null || m > budget) break;
    streak++;
  }
  return streak;
}

final todayProvider = NotifierProvider<TodayNotifier, TodayData>(
  TodayNotifier.new,
);

final todayStatsProvider = Provider<TodayStats>(
  (ref) => ref.watch(todayProvider).stats,
);

final noiseProvider = Provider<NoiseResult>((ref) {
  final now = ref.watch(clockProvider)();
  final rules = ref.watch(rulesProvider);
  return computeNoise(
    intervals: ref.watch(todayProvider).intervals ?? FakeData.intervals(now),
    dailyLimitsMinutes: {
      for (final p in rules.loudApps)
        if (rules.limits[p] != null) p: rules.limits[p]!,
    },
    now: now,
  );
});

// ---------------------------------------------------------------------------
// Insights history

class History {
  const History({
    required this.month,
    required this.previousWeekTotal,
    required this.previousMonthTotal,
  });

  /// Last 30 days ending today, oldest first.
  final List<int> month;
  final int previousWeekTotal;
  final int previousMonthTotal;

  List<int> get week => month.sublist(month.length - 7);
}

class HistoryNotifier extends Notifier<History> {
  @override
  History build() {
    if (!ref.watch(deviceDataProvider)) {
      return const History(
        month: FakeData.month,
        previousWeekTotal: FakeData.previousWeekTotal,
        previousMonthTotal: FakeData.previousMonthTotal,
      );
    }
    Future.microtask(refresh);
    return History(
      month: List.filled(30, 0),
      previousWeekTotal: 0,
      previousMonthTotal: 0,
    );
  }

  Future<void> refresh() async {
    if (!ref.read(deviceDataProvider)) return;
    final days = await ref.read(blockerChannelProvider).dailyTotals(days: 60);
    if (days.length < 60) return;
    final values = [for (final (_, m) in days) m];
    int sum(Iterable<int> v) => v.fold(0, (a, b) => a + b);
    state = History(
      month: values.sublist(30),
      previousWeekTotal: sum(values.sublist(46, 53)),
      previousMonthTotal: sum(values.sublist(0, 30)),
    );
  }
}

final historyProvider = NotifierProvider<HistoryNotifier, History>(
  HistoryNotifier.new,
);

final plansProvider = Provider<List<Plan>>((_) => FakeData.plans);

// ---------------------------------------------------------------------------
// Onboarding app selection

/// Social and video apps eligible for pre-selection (top 3 by usage).
const socialPackages = {
  ...FakeData.socialPackages,
  'com.zhiliaoapp.musically',
  'com.ss.android.ugc.trill',
  'in.mohalla.video',
  'in.mohalla.sharechat',
  'com.eterno.shortvideos',
  'com.netflix.mediaclient',
  'in.startv.hotstar',
  'com.amazon.avod.thirdpartyclient',
  'com.pinterest',
  'com.linkedin.android',
  'com.instagram.barcelona',
};

/// Selection on the pick-apps screen: top 3 social/video apps preselected.
class PickedAppsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final apps = ref.watch(installedAppsProvider).value ?? const [];
    final saved = ref.read(rulesProvider).loudApps;
    // Coming back to the list (or changing apps from Rules later): start
    // from what the user already picked.
    if ((ref.read(deviceDataProvider) || ref.read(onboardingDoneProvider)) &&
        saved.isNotEmpty) {
      return saved.toSet();
    }
    return apps
        .where((a) => socialPackages.contains(a.package))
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

// ---------------------------------------------------------------------------
// Focus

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

/// Running focus session, mirrored in the native engine so blocking holds
/// even when Unloud is closed.
class FocusNotifier extends Notifier<FocusSession?> {
  @override
  FocusSession? build() {
    if (ref.watch(deviceDataProvider)) Future.microtask(restore);
    return null;
  }

  /// Picks up a session that is still running (after an app restart), and
  /// drops one the engine already ended while Unloud was in the background.
  Future<void> restore() async {
    if (!ref.read(deviceDataProvider)) return;
    final f = await ref.read(blockerChannelProvider).focusState();
    if (f == null) return;
    if (!f.running) {
      if (state != null) state = null;
      return;
    }
    state = FocusSession(
      label: f.label,
      minutes: f.minutes,
      strict: f.strict,
      startedAt: f.endsAt.subtract(Duration(minutes: f.minutes)),
    );
  }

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
    if (ref.read(deviceDataProvider)) {
      unawaited(
        ref
            .read(blockerChannelProvider)
            .startFocus(minutes: minutes, strict: strict, label: label),
      );
    }
  }

  /// Ends the session. [completed] means the timer ran out; otherwise the
  /// user ended it early (refused natively for strict sessions).
  Future<void> end({bool completed = false}) async {
    state = null;
    if (ref.read(deviceDataProvider)) {
      await ref.read(blockerChannelProvider).endFocus(force: completed);
    }
  }
}

final focusProvider = NotifierProvider<FocusNotifier, FocusSession?>(
  FocusNotifier.new,
);
