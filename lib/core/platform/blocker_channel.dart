import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';

import '../../data/models.dart';
import '../../data/rules_json.dart';
import '../../features/today/noise_score.dart';

/// Dart side of the native blocking engine: MethodChannel
/// "app.unloud/blocker" and EventChannel "app.unloud/blocker/events"
/// (docs/03-architecture.md, platform channel table).
///
/// Every call degrades to a safe default when the platform has no
/// implementation (tests, iOS before its engine lands).
class BlockerChannel {
  BlockerChannel({MethodChannel? methods, EventChannel? events})
    : _m = methods ?? const MethodChannel('app.unloud/blocker'),
      _e = events ?? const EventChannel('app.unloud/blocker/events');

  final MethodChannel _m;
  final EventChannel _e;

  Future<T?> _call<T>(String method, [Map<String, Object?>? args]) async {
    try {
      return await _m.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    }
  }

  Future<BlockerPermissions> permissions() async {
    final m = await _call<Map<Object?, Object?>>('permissions');
    return BlockerPermissions.fromMap(m ?? const {});
  }

  /// [which]: usage | overlay | notifications | battery | appDetails.
  Future<void> openSettings(String which) =>
      _call<void>('openSettings', {'which': which});

  /// iOS: asks for Screen Time access. True when granted.
  Future<bool> requestAuthorization() async =>
      await _call<bool>('requestAuthorization') ?? false;

  /// iOS: shows Apple's app picker. Unloud gets opaque tokens, never names,
  /// so this returns only how many apps, categories and sites are picked.
  Future<PickedCount> pickApps() async =>
      PickedCount.fromMap(await _call<Map<Object?, Object?>>('pickApps'));

  Future<PickedCount> pickedCount() async =>
      PickedCount.fromMap(await _call<Map<Object?, Object?>>('pickedCount'));

  Future<List<AppInfo>> launchableApps({int withUsageDays = 7}) async {
    final list = await _call<List<Object?>>('launchableApps', {
      'withUsageDays': withUsageDays,
    });
    return [
      for (final e in list ?? const <Object?>[])
        if (e is Map)
          AppInfo(
            package: e['package'] as String,
            label: e['label'] as String,
            avgMinutesPerDay: (e['avgMinutesPerDay'] as num?)?.toInt() ?? 0,
          ),
    ];
  }

  Future<void> saveRules(Rules rules, {required bool pro}) => _call<void>(
    'saveRules',
    {'json': jsonEncode(rulesToJson(rules, pro: pro))},
  );

  Future<void> startMonitor() => _call<void>('startMonitor');

  Future<void> stopMonitor() => _call<void>('stopMonitor');

  Future<NativeTodayStats?> todayStats() async {
    final m = await _call<Map<Object?, Object?>>('todayStats');
    return m == null ? null : NativeTodayStats.fromMap(m);
  }

  /// Loud minutes per day, oldest first.
  Future<List<(DateTime, int)>> dailyTotals({int days = 7}) async {
    final list = await _call<List<Object?>>('dailyTotals', {'days': days});
    return [
      for (final e in list ?? const <Object?>[])
        if (e is Map)
          (
            DateTime.parse(e['date'] as String),
            (e['loudMinutes'] as num).toInt(),
          ),
    ];
  }

  /// Returns the unlocks left, or null when the unlock was refused.
  Future<int?> grantUnlock(int minutes, {String? package}) async {
    final m = await _call<Map<Object?, Object?>>('grantUnlock', {
      'minutes': minutes,
      'package': ?package,
    });
    if (m == null || m['ok'] != true) return null;
    return (m['unlocksLeft'] as num).toInt();
  }

  Future<void> startFocus({
    required int minutes,
    required bool strict,
    required String label,
  }) => _call<void>('startFocus', {
    'minutes': minutes,
    'strict': strict,
    'label': label,
  });

  /// False when a strict session refused to end.
  Future<bool> endFocus({bool force = false}) async {
    final m = await _call<Map<Object?, Object?>>('endFocus', {'force': force});
    return m?['ok'] == true;
  }

  Future<NativeFocus?> focusState() async {
    final m = await _call<Map<Object?, Object?>>('focusState');
    if (m == null) return null;
    return NativeFocus(
      running: m['running'] == true,
      endsAt: DateTime.fromMillisecondsSinceEpoch(
        (m['endsAtMs'] as num?)?.toInt() ?? 0,
      ),
      strict: m['strict'] == true,
      label: (m['label'] as String?) ?? '',
      minutes: (m['minutes'] as num?)?.toInt() ?? 0,
    );
  }

  Future<void> goHome() => _call<void>('goHome');

  /// Closes the pause screen without leaving the app behind it (the block
  /// has ended).
  Future<void> dismissShield() => _call<void>('dismissShield');

  /// What the engine saw last; for the Blocking check screen.
  Future<BlockerDiagnostics?> diagnostics() async {
    final m = await _call<Map<Object?, Object?>>('diagnostics');
    if (m == null) return null;
    DateTime? at(Object? ms) => (ms as num?) == null || ms == 0
        ? null
        : DateTime.fromMillisecondsSinceEpoch(ms!.toInt());
    return BlockerDiagnostics(
      serviceRunning: m['serviceRunning'] == true,
      lastSeenPackage: m['lastSeenPackage'] as String?,
      lastSeenAt: at(m['lastSeenMs']),
      lastBlockAt: at(m['lastBlockMs']),
      lastShownVia: m['lastShownVia'] as String?,
      loudApps: (m['loudApps'] as num?)?.toInt() ?? 0,
      lastError: m['lastError'] as String?,
    );
  }

  /// Android: lower-case `Build.MANUFACTURER`, e.g. "xiaomi"; null elsewhere.
  Future<String?> manufacturer() async {
    final m = await _call<Map<Object?, Object?>>('deviceInfo');
    return m?['manufacturer'] as String?;
  }

  /// Android: opens the phone maker's autostart screen. False if none.
  Future<bool> openAutostart() async =>
      await _call<bool>('openAutostart') ?? false;

  /// What the shield is blocking right now, or null if nothing is.
  Future<ShieldContext?> shieldContext() async {
    final m = await _call<Map<Object?, Object?>>('shieldContext');
    if (m == null || m['reason'] == null || m['package'] == null) return null;
    return ShieldContext(
      package: m['package'] as String,
      label: (m['label'] as String?) ?? m['package'] as String,
      reason: BlockReason.values.byName(m['reason'] as String),
      usedMin: (m['usedMin'] as num?)?.toInt() ?? 0,
      limitMin: (m['limitMin'] as num?)?.toInt() ?? 0,
      until: DateTime.fromMillisecondsSinceEpoch(
        (m['untilMs'] as num?)?.toInt() ?? 0,
      ),
      unlocksLeft: (m['unlocksLeft'] as num?)?.toInt() ?? 0,
      maxUnlocks: (m['maxUnlocks'] as num?)?.toInt() ?? 3,
      strict: m['strict'] == true,
    );
  }

  /// focusEnded, rulesChanged.
  Stream<BlockerEvent> get events => _e.receiveBroadcastStream().map((e) {
    final m = e as Map<Object?, Object?>;
    return BlockerEvent(
      m['type'] as String,
      Map<String, Object?>.from((m['data'] as Map?) ?? const {}),
    );
  });
}

class BlockerEvent {
  const BlockerEvent(this.type, this.data);

  final String type;
  final Map<String, Object?> data;
}

class BlockerPermissions {
  const BlockerPermissions({
    required this.usageAccess,
    required this.overlay,
    required this.notifications,
    required this.batteryUnrestricted,
    required this.serviceRunning,
  });

  factory BlockerPermissions.fromMap(Map<Object?, Object?> m) =>
      BlockerPermissions(
        usageAccess: m['usageAccess'] == true,
        overlay: m['overlay'] == true,
        notifications: m['notifications'] == true,
        batteryUnrestricted: m['batteryUnrestricted'] == true,
        serviceRunning: m['serviceRunning'] == true,
      );

  final bool usageAccess;
  final bool overlay;
  final bool notifications;
  final bool batteryUnrestricted;
  final bool serviceRunning;

  bool get canBlock => usageAccess && overlay;
}

class NativeTodayStats {
  const NativeTodayStats({
    required this.loudMinutes,
    required this.pickups,
    required this.perApp,
    required this.blockedOpens,
    this.intervals = const [],
  });

  factory NativeTodayStats.fromMap(Map<Object?, Object?> m) => NativeTodayStats(
    loudMinutes: (m['loudMinutes'] as num?)?.toInt() ?? 0,
    pickups: (m['pickups'] as num?)?.toInt() ?? 0,
    perApp: {
      for (final e in (m['perApp'] as List?) ?? const [])
        (e as Map)['package'] as String: (e['minutes'] as num).toInt(),
    },
    blockedOpens: (m['blockedOpens'] as num?)?.toInt() ?? 0,
  );

  final int loudMinutes;
  final int pickups;
  final Map<String, int> perApp;
  final int blockedOpens;

  /// Merged loud-app foreground intervals today, for the noise score.
  final List<UsageInterval> intervals;
}

class PickedCount {
  const PickedCount(this.apps, this.categories, this.websites);

  factory PickedCount.fromMap(Map<Object?, Object?>? m) => PickedCount(
    (m?['apps'] as num?)?.toInt() ?? 0,
    (m?['categories'] as num?)?.toInt() ?? 0,
    (m?['websites'] as num?)?.toInt() ?? 0,
  );

  final int apps;
  final int categories;
  final int websites;

  bool get isEmpty => apps + categories + websites == 0;
}

class NativeFocus {
  const NativeFocus({
    required this.running,
    required this.endsAt,
    required this.strict,
    required this.label,
    required this.minutes,
  });

  final bool running;
  final DateTime endsAt;
  final bool strict;
  final String label;
  final int minutes;
}

class BlockerDiagnostics {
  const BlockerDiagnostics({
    required this.serviceRunning,
    required this.lastSeenPackage,
    required this.lastSeenAt,
    required this.lastBlockAt,
    required this.lastShownVia,
    required this.loudApps,
    this.lastError,
  });

  final bool serviceRunning;
  final String? lastError;
  final String? lastSeenPackage;
  final DateTime? lastSeenAt;
  final DateTime? lastBlockAt;

  /// activity | overlay | failed | null (still deciding)
  final String? lastShownVia;
  final int loudApps;
}
