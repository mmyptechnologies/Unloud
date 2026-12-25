import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unloud/app/app.dart';
import 'package:unloud/app/onboarding_state.dart';
import 'package:unloud/app/router.dart';
import 'package:unloud/data/device.dart';
import 'package:unloud/data/entitlement_service.dart';
import 'package:unloud/data/models.dart';
import 'package:unloud/data/providers.dart';
import 'package:unloud/data/rules_json.dart';

/// Onboarding and Today against a fake native engine, the way the real app
/// runs (device data on, rules saved on the phone).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const methods = MethodChannel('app.unloud/blocker');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> calls;
  late Map<String, bool> perms;

  setUp(() {
    calls = [];
    perms = {
      'usageAccess': true,
      'overlay': true,
      'notifications': true,
      'serviceRunning': true,
    };
    messenger.setMockMethodCallHandler(methods, (c) async {
      calls.add(c);
      return switch (c.method) {
        'permissions' => {...perms, 'batteryUnrestricted': false},
        'launchableApps' => [
          {
            'package': 'com.whatsapp',
            'label': 'WhatsApp',
            'avgMinutesPerDay': 90,
          },
          {
            'package': 'com.zhiliaoapp.musically',
            'label': 'TikTok',
            'avgMinutesPerDay': 80,
          },
          {
            'package': 'com.instagram.android',
            'label': 'Insta',
            'avgMinutesPerDay': 60,
          },
          {
            'package': 'org.wikipedia',
            'label': 'Wikipedia',
            'avgMinutesPerDay': 5,
          },
        ],
        'todayStats' => {
          'loudMinutes': 33,
          'pickups': 7,
          'perApp': [
            {'package': 'com.instagram.android', 'minutes': 33},
          ],
          'intervals': [],
          'blockedOpens': 1,
        },
        'dailyTotals' => <Object>[],
        'focusState' => {'running': false},
        'deviceInfo' => {'manufacturer': 'xiaomi', 'sdk': 35},
        'pickedCount' || 'pickApps' => {'apps': 2, 'categories': 1},
        'requestAuthorization' => true,
        'diagnostics' => {
          'serviceRunning': true,
          'lastSeenPackage': 'com.instagram.android',
          'lastSeenMs': DateTime(2026, 12, 3, 23, 40).millisecondsSinceEpoch,
          'lastBlockMs': DateTime(2026, 12, 3, 23, 41).millisecondsSinceEpoch,
          'lastShownVia': 'overlay',
          'loudApps': 1,
        },
        _ => null,
      };
    });
  });

  tearDown(() => messenger.setMockMethodCallHandler(methods, null));

  Future<ProviderContainer> boot(
    WidgetTester tester, {
    TargetPlatform platform = TargetPlatform.android,
    Map<String, Object> saved = const {},
  }) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(saved);
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        deviceDataProvider.overrideWithValue(true),
        prefsProvider.overrideWithValue(prefs),
        platformProvider.overrideWithValue(platform),
        entitlementProvider.overrideWith(
          (_) => Stream.value(const EntitlementState(pro: false)),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const UnloudApp()),
    );
    await tester.pumpAndSettle();
    return container;
  }

  test('native rules follow delayed Pro activation and revocation', () async {
    final changes = StreamController<EntitlementState>();
    addTearDown(changes.close);
    final container = ProviderContainer(
      overrides: [
        deviceDataProvider.overrideWithValue(true),
        entitlementProvider.overrideWith((_) => changes.stream),
      ],
    );
    addTearDown(container.dispose);
    container.read(onboardingDoneProvider.notifier).complete();
    bindBlockingEntitlement(container);
    final rules = container.read(rulesProvider.notifier);
    rules.setLoudApps(['org.wikipedia']);
    await rules.syncAndStart();
    bool lastPro() {
      final saved = calls.lastWhere((c) => c.method == 'saveRules');
      return jsonDecode((saved.arguments as Map)['json'] as String)['pro']
          as bool;
    }

    expect(lastPro(), false);
    for (final pro in [true, false]) {
      changes.add(EntitlementState(pro: pro));
      await Future<void>.delayed(Duration.zero);
      await container.pump();
      expect(container.read(proProvider), pro);
      expect(lastPro(), pro);
    }
  });

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  testWidgets('Android: real apps, default rules, saved and sent to engine', (
    tester,
  ) async {
    final c = await boot(tester);
    await tapText(tester, 'Get started');
    // Usage access is already on, so Continue goes straight to the apps.
    await tapText(tester, 'Continue to settings');
    expect(find.text('Which apps distract you most?'), findsOneWidget);
    // Social/video apps are preselected; WhatsApp and Wikipedia are not.
    expect(find.text('2 apps selected'), findsOneWidget);
    await tapText(tester, 'Continue');
    await tapText(tester, 'Continue to settings'); // overlay: granted
    await tapText(tester, 'Continue to settings'); // notifications: granted
    expect(find.text('Keep Unloud running'), findsOneWidget);
    expect(find.textContaining('Autostart'), findsOneWidget); // Xiaomi help
    expect(find.text('Open autostart settings'), findsOneWidget);
    await tapText(tester, 'Continue');
    expect(find.text('Turn your phone down.'), findsOneWidget);

    final rules = c.read(rulesProvider);
    expect(rules.loudApps.toSet(), {
      'com.zhiliaoapp.musically',
      'com.instagram.android',
    });
    expect(rules.limits['com.instagram.android'], 45);
    expect(rules.limits['com.zhiliaoapp.musically'], 15);
    expect(rules.quietHours.map((q) => q.name), [
      'Bedtime',
      'Mornings',
      'Work',
    ]);

    final prefs = c.read(prefsProvider)!;
    expect(prefs.getBool(PrefKeys.onboardingDone), true);
    expect(rulesFromJson(prefs.getString(PrefKeys.rules))!.loudApps.length, 2);
    final saved = calls.lastWhere((c) => c.method == 'saveRules');
    final json = jsonDecode((saved.arguments as Map)['json'] as String);
    expect(json['pro'], false);
    expect(calls.any((c) => c.method == 'startMonitor'), true);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Android: denied permission explains and moves on', (
    tester,
  ) async {
    perms['usageAccess'] = false;
    await boot(tester);
    await tapText(tester, 'Get started');
    await tapText(tester, 'Continue to settings');
    expect(calls.where((c) => c.method == 'openSettings').single.arguments, {
      'which': 'usage',
    });
    // Coming back without granting it.
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pumpAndSettle();
    expect(find.textContaining("can't see your loud apps"), findsOneWidget);
    await tapText(tester, 'Not now');
    expect(find.text('Which apps distract you most?'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('returning user opens on Today with real usage', (tester) async {
    final rules = Rules(
      loudApps: const ['com.instagram.android'],
      limits: const {'com.instagram.android': 45},
      quietHours: defaultQuietHours,
      strict: false,
    );
    await boot(
      tester,
      saved: {
        PrefKeys.onboardingDone: true,
        PrefKeys.rules: jsonEncode(rulesToJson(rules, pro: true)),
        PrefKeys.appLabels: jsonEncode({'com.instagram.android': 'Insta'}),
      },
    );
    expect(find.text('DISTRACTING TIME'), findsOneWidget);
    expect(find.text('33m'), findsWidgets);
    expect(find.text('7'), findsOneWidget); // pickups
    expect(find.text('Insta'), findsOneWidget);
    expect(find.text('33m / 45m'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Today warns when blocking permissions are off', (tester) async {
    perms['overlay'] = false;
    await boot(
      tester,
      saved: {
        PrefKeys.onboardingDone: true,
        PrefKeys.rules: jsonEncode(
          rulesToJson(
            const Rules(
              loudApps: ['com.instagram.android'],
              limits: {'com.instagram.android': 45},
              quietHours: [],
              strict: false,
            ),
            pro: true,
          ),
        ),
      },
    );
    expect(find.textContaining('Blocking is off'), findsOneWidget);
    await tapText(tester, 'Fix');
    expect(calls.last.arguments, {'which': 'overlay'});
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Today restarts a stopped engine and says so if it stays off', (
    tester,
  ) async {
    perms['serviceRunning'] = false;
    await boot(
      tester,
      saved: {
        PrefKeys.onboardingDone: true,
        PrefKeys.rules: jsonEncode(
          rulesToJson(
            const Rules(
              loudApps: ['com.facebook.katana'],
              limits: {'com.facebook.katana': 30},
              quietHours: defaultQuietHours,
              strict: false,
            ),
            pro: true,
          ),
        ),
      },
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(calls.any((c) => c.method == 'startMonitor'), true);
    expect(find.textContaining('Blocking stopped'), findsOneWidget);
    await tapText(tester, 'Check');
    expect(find.text('Blocking check'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('iPhone: Screen Time access and Apple picker', (tester) async {
    await boot(tester, platform: TargetPlatform.iOS);
    await tapText(tester, 'Get started');
    expect(find.text('Unloud needs Screen Time access'), findsOneWidget);
    await tapText(tester, 'Continue to settings');
    expect(find.text('2 apps · 1 category'), findsOneWidget);
    await tapText(tester, 'Change apps');
    expect(calls.any((c) => c.method == 'pickApps'), true);
    await tapText(tester, 'Continue');
    expect(find.text('Turn your phone down.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Blocking check shows what the engine saw', (tester) async {
    perms['overlay'] = false;
    final c = await boot(
      tester,
      saved: {
        PrefKeys.onboardingDone: true,
        PrefKeys.appLabels: jsonEncode({'com.instagram.android': 'Insta'}),
      },
    );
    c.read(routerProvider).push('/settings/blocking-check');
    await tester.pumpAndSettle();
    expect(find.text('Blocking check'), findsOneWidget);
    expect(find.text('Insta'), findsOneWidget);
    expect(find.text('11:41 PM, shown over the app'), findsOneWidget);
    expect(find.text('Off'), findsWidgets); // overlay + battery
    await tapText(tester, 'Display over other apps');
    expect(calls.last.arguments, {'which': 'overlay'});
    await tester.pumpWidget(const SizedBox());
  });

  test('quiet streak counts back from yesterday since setup', () {
    final today = DateTime(2026, 12, 3, 15);
    List<(DateTime, int)> days(List<int> m) => [
      for (var i = 0; i < m.length; i++)
        (DateTime(2026, 12, 3 - (m.length - 1 - i)), m[i]),
    ];
    // 29 Nov … 3 Dec, budget 60.
    expect(
      quietStreak(
        days: days([90, 40, 50, 60, 20]),
        budget: 60,
        since: DateTime(2026, 11, 1),
        todayMinutes: 20,
        today: today,
      ),
      4,
    );
    // Over budget today: today doesn't count, the run before still does.
    expect(
      quietStreak(
        days: days([90, 40, 50, 60, 80]),
        budget: 60,
        since: DateTime(2026, 11, 1),
        todayMinutes: 80,
        today: today,
      ),
      3,
    );
    // Days before setup never count.
    expect(
      quietStreak(
        days: days([10, 10, 10, 10, 10]),
        budget: 60,
        since: DateTime(2026, 12, 2),
        todayMinutes: 10,
        today: today,
      ),
      2,
    );
  });

  test('rules JSON round trip', () {
    const r = Rules(
      loudApps: ['a', 'b'],
      limits: {'a': 10, 'b': 20},
      quietHours: defaultQuietHours,
      strict: true,
      maxUnlocksPerDay: 2,
    );
    final back = rulesFromJson(jsonEncode(rulesToJson(r, pro: false)))!;
    expect(back.loudApps, r.loudApps);
    expect(back.limits, r.limits);
    expect(back.strict, true);
    expect(back.maxUnlocksPerDay, 2);
    expect(back.quietHours[1].days, {1, 2, 3, 4, 5, 6});
    expect(back.quietHours[2].enabled, false);
    expect(rulesFromJson('{oops'), isNull);
  });
}
