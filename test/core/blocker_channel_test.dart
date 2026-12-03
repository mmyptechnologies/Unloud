import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unloud/core/platform/blocker_channel.dart';
import 'package:unloud/data/rules_json.dart';
import 'package:unloud/data/models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const methods = MethodChannel('app.unloud/blocker');
  final calls = <MethodCall>[];
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void answer(Object? Function(MethodCall) f) {
    messenger.setMockMethodCallHandler(methods, (c) async {
      calls.add(c);
      return f(c);
    });
  }

  tearDown(() {
    calls.clear();
    messenger.setMockMethodCallHandler(methods, null);
  });

  final rules = Rules(
    loudApps: const ['ig'],
    limits: const {'ig': 45},
    quietHours: const [
      QuietHoursRule(
        id: 'bed',
        name: 'Bedtime',
        start: 23 * 60,
        end: 7 * 60 + 5,
        days: {7, 1, 3},
        enabled: true,
      ),
    ],
    strict: true,
  );

  test('rules JSON matches what the Kotlin engine parses', () {
    final j = rulesToJson(rules, pro: true);
    expect(j['loudApps'], ['ig']);
    expect(j['limits'], {'ig': 45});
    expect(j['strict'], true);
    expect(j['pro'], true);
    expect(j['maxUnlocksPerDay'], 3);
    final q = (j['quietHours']! as List).single as Map;
    expect(q['start'], '23:00');
    expect(q['end'], '07:05');
    expect(q['days'], [1, 3, 7]);
    expect(q['apps'], 'all');
  });

  test('saveRules sends the JSON string', () async {
    answer((_) => null);
    await BlockerChannel().saveRules(rules, pro: false);
    expect(calls.single.method, 'saveRules');
    final sent = jsonDecode((calls.single.arguments as Map)['json'] as String);
    expect(sent['pro'], false);
  });

  test('missing platform implementation gives safe defaults', () async {
    final ch = BlockerChannel();
    expect((await ch.permissions()).canBlock, false);
    expect(await ch.launchableApps(), isEmpty);
    expect(await ch.shieldContext(), isNull);
    expect(await ch.grantUnlock(5), isNull);
    expect(await ch.endFocus(), false);
  });

  test('parses permissions, apps and stats', () async {
    answer(
      (c) => switch (c.method) {
        'permissions' => {
          'usageAccess': true,
          'overlay': true,
          'notifications': false,
          'batteryUnrestricted': false,
          'serviceRunning': true,
        },
        'launchableApps' => [
          {'package': 'ig', 'label': 'Instagram', 'avgMinutesPerDay': 72},
        ],
        'todayStats' => {
          'loudMinutes': 30,
          'pickups': 12,
          'perApp': [
            {'package': 'ig', 'minutes': 30},
          ],
          'blockedOpens': 2,
        },
        'dailyTotals' => [
          {'date': '2026-12-02', 'loudMinutes': 80},
        ],
        _ => null,
      },
    );
    final ch = BlockerChannel();
    final p = await ch.permissions();
    expect(p.canBlock, true);
    expect(p.serviceRunning, true);
    expect((await ch.launchableApps()).single.label, 'Instagram');
    final s = (await ch.todayStats())!;
    expect(s.perApp, {'ig': 30});
    expect(s.blockedOpens, 2);
    final d = await ch.dailyTotals();
    expect(d.single.$1, DateTime(2026, 12, 2));
    expect(d.single.$2, 80);
  });

  test('shield context and unlock', () async {
    answer(
      (c) => switch (c.method) {
        'shieldContext' => {
          'package': 'ig',
          'label': 'Instagram',
          'reason': 'quietHours',
          'usedMin': 10,
          'limitMin': 45,
          'untilMs': DateTime(2026, 12, 4, 7).millisecondsSinceEpoch,
          'unlocksLeft': 2,
          'maxUnlocks': 3,
          'strict': true,
        },
        'grantUnlock' => {'ok': false, 'unlocksLeft': 2},
        _ => null,
      },
    );
    final ch = BlockerChannel();
    final s = (await ch.shieldContext())!;
    expect(s.reason, BlockReason.quietHours);
    expect(s.until, DateTime(2026, 12, 4, 7));
    expect(s.strict, true);
    expect(await ch.grantUnlock(5, package: 'ig'), isNull);
    expect((calls.last.arguments as Map)['package'], 'ig');
  });
}
