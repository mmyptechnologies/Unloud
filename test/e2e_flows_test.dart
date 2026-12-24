import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unloud/app/app.dart';
import 'package:unloud/core/ui/rows.dart';
import 'package:unloud/core/ui/u_icon.dart';
import 'package:unloud/data/device.dart';
import 'package:unloud/data/models.dart';
import 'package:unloud/data/rules_json.dart';

/// End-to-end flows after onboarding, against a fake native engine: Rules,
/// daily limits, quiet hours, changing loud apps, Go quiet, Insights and
/// Settings. Every change must be saved on the phone and sent to the engine.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const methods = MethodChannel('app.unloud/blocker');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const ig = 'com.instagram.android';
  const yt = 'com.google.android.youtube';
  const tt = 'com.zhiliaoapp.musically';

  late List<MethodCall> calls;
  late Map<String, Object?> focus;

  setUp(() {
    calls = [];
    focus = {'running': false};
    messenger.setMockMethodCallHandler(methods, (c) async {
      calls.add(c);
      final args = (c.arguments as Map?) ?? const {};
      switch (c.method) {
        case 'startFocus':
          final minutes = args['minutes'] as int;
          focus = {
            'running': true,
            'minutes': minutes,
            'strict': args['strict'],
            'label': args['label'],
            'endsAtMs': DateTime.now()
                .add(Duration(minutes: minutes))
                .millisecondsSinceEpoch,
          };
          return null;
        case 'endFocus':
          if (focus['strict'] == true && args['force'] != true) {
            return {'ok': false};
          }
          focus = {'running': false};
          return {'ok': true};
      }
      return switch (c.method) {
        'permissions' => {
          'usageAccess': true,
          'overlay': true,
          'notifications': true,
          'serviceRunning': true,
          'batteryUnrestricted': true,
        },
        'launchableApps' => [
          {'package': ig, 'label': 'Instagram', 'avgMinutesPerDay': 60},
          {'package': yt, 'label': 'YouTube', 'avgMinutesPerDay': 50},
          {'package': tt, 'label': 'TikTok', 'avgMinutesPerDay': 40},
        ],
        'todayStats' => {
          'loudMinutes': 40,
          'pickups': 12,
          'perApp': [
            {'package': ig, 'minutes': 30},
            {'package': yt, 'minutes': 10},
          ],
          'intervals': [],
          'blockedOpens': 2,
        },
        'dailyTotals' => [
          for (var i = 59; i >= 0; i--)
            {
              'date': DateTime.now()
                  .subtract(Duration(days: i))
                  .toIso8601String(),
              'loudMinutes': i < 30 ? 40 : 60,
            },
        ],
        'focusState' => focus,
        'deviceInfo' => {'manufacturer': 'oneplus', 'sdk': 34},
        _ => null,
      };
    });
  });

  tearDown(() => messenger.setMockMethodCallHandler(methods, null));

  Future<SharedPreferences> boot(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915) * 2.625;
    tester.view.devicePixelRatio = 2.625; // OnePlus 9 class screen
    addTearDown(tester.view.reset);
    const rules = Rules(
      loudApps: [ig, yt],
      limits: {ig: 45, yt: 30},
      quietHours: defaultQuietHours,
      strict: false,
    );
    SharedPreferences.setMockInitialValues({
      PrefKeys.onboardingDone: true,
      PrefKeys.rules: jsonEncode(rulesToJson(rules, pro: true)),
      PrefKeys.appLabels: jsonEncode({ig: 'Instagram', yt: 'YouTube'}),
      PrefKeys.installedOn: '2026-11-01T00:00:00.000',
    });
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        deviceDataProvider.overrideWithValue(true),
        prefsProvider.overrideWithValue(prefs),
        platformProvider.overrideWithValue(TargetPlatform.android),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const UnloudApp()),
    );
    await tester.pumpAndSettle();
    return prefs;
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Finder iconButton(String label) =>
      find.byWidgetPredicate((w) => w is UIconButton && w.label == label);

  Rules lastSentRules() {
    final c = calls.lastWhere((c) => c.method == 'saveRules');
    return rulesFromJson((c.arguments as Map)['json'] as String)!;
  }

  Rules savedRules(SharedPreferences prefs) =>
      rulesFromJson(prefs.getString(PrefKeys.rules))!;

  Future<void> holdToEnd(WidgetTester tester) async {
    final g = await tester.startGesture(
      tester.getCenter(find.text('Hold to end early')),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 100));
    await g.up();
    await tester.pumpAndSettle();
  }

  testWidgets('daily limit: edit, save, sent to engine, shown on Today', (
    tester,
  ) async {
    final prefs = await boot(tester);
    expect(find.text('30m / 45m'), findsOneWidget);

    await tapText(tester, 'Rules');
    expect(find.text('45 min'), findsOneWidget);
    await tapText(tester, 'Instagram');
    expect(find.text('Daily limit'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Increase'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Increase'));
    await tester.pumpAndSettle();
    expect(find.text('55 min'), findsOneWidget);
    await tapText(tester, 'Save');

    expect(find.text('Quiet rules'), findsOneWidget);
    expect(find.text('55 min'), findsOneWidget);
    expect(lastSentRules().limits[ig], 55);
    expect(savedRules(prefs).limits[ig], 55);

    await tapText(tester, 'Today');
    expect(find.text('30m / 55m'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('quiet hours: toggle, add, edit and delete rules', (
    tester,
  ) async {
    final prefs = await boot(tester);
    await tapText(tester, 'Rules');

    // Turn Work on from its switch.
    final work = find.ancestor(
      of: find.text('Work'),
      matching: find.byType(SwitchRow),
    );
    await tester.tap(find.descendant(of: work, matching: find.byType(USwitch)));
    await tester.pumpAndSettle();
    expect(
      lastSentRules().quietHours.firstWhere((r) => r.id == 'work').enabled,
      isTrue,
    );

    // New rule with a name and weekend days only.
    await tester.tap(iconButton('New rule'));
    await tester.pumpAndSettle();
    expect(find.text('New quiet hours'), findsOneWidget);
    expect(find.text('Delete rule'), findsNothing);
    await tester.enterText(find.byType(TextField), 'Dinner');
    for (final d in ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday']) {
      await tester.tap(find.bySemanticsLabel(d));
    }
    await tester.pumpAndSettle();
    await tapText(tester, 'Save');
    expect(find.text('Dinner'), findsOneWidget);
    final dinner = lastSentRules().quietHours.firstWhere(
      (r) => r.name == 'Dinner',
    );
    expect(dinner.days, {6, 7});
    expect(dinner.enabled, isTrue);

    // No days: Save is disabled.
    await tapText(tester, 'Dinner');
    await tester.tap(find.bySemanticsLabel('Saturday'));
    await tester.tap(find.bySemanticsLabel('Sunday'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Quiet hours'), findsWidgets); // still on the editor

    // Delete it.
    await tapText(tester, 'Delete rule');
    expect(find.text('Dinner'), findsNothing);
    expect(savedRules(prefs).quietHours.map((r) => r.id), [
      'bed',
      'mornings',
      'work',
    ]);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('strict mode switch is saved and sent to the engine', (
    tester,
  ) async {
    await boot(tester);
    await tapText(tester, 'Rules');
    final strict = find.ancestor(
      of: find.text('Strict mode'),
      matching: find.byType(SwitchRow),
    );
    await tester.ensureVisible(strict);
    await tester.tap(
      find.descendant(of: strict, matching: find.byType(USwitch)),
    );
    await tester.pumpAndSettle();
    expect(lastSentRules().strict, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('loud apps can be changed after onboarding', (tester) async {
    final prefs = await boot(tester);
    await tapText(tester, 'Rules');
    await tapText(tester, 'Change blocked apps');
    expect(find.text('Which apps distract you most?'), findsOneWidget);
    expect(find.text('2 apps selected'), findsOneWidget);

    await tapText(tester, 'YouTube'); // drop
    await tapText(tester, 'TikTok'); // add
    calls.clear();
    await tapText(tester, 'Save');

    expect(find.text('Quiet rules'), findsOneWidget);
    expect(find.text('TikTok'), findsOneWidget);
    expect(find.text('YouTube'), findsNothing);
    expect(find.text('15 min'), findsOneWidget); // TikTok default limit
    expect(savedRules(prefs).loudApps, [ig, tt]);
    expect(lastSentRules().loudApps, [ig, tt]);
    expect(calls.map((c) => c.method), contains('startMonitor'));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Go quiet: start 25 min, engine told, hold to end early', (
    tester,
  ) async {
    await boot(tester);
    await tapText(tester, 'Go quiet');
    expect(
      find.text('Every distracting app stays blocked until the timer ends.'),
      findsOneWidget,
    );
    await tapText(tester, '25m');
    await tapText(tester, 'Start');

    final start = calls.lastWhere((c) => c.method == 'startFocus');
    expect(start.arguments, {
      'minutes': 25,
      'strict': false,
      'label': 'Deep work',
    });
    expect(find.text('GOING QUIET'), findsOneWidget);
    expect(find.text('2 apps silenced'), findsOneWidget);
    expect(find.text('of 25:00'), findsOneWidget);

    await holdToEnd(tester);
    final end = calls.lastWhere((c) => c.method == 'endFocus');
    expect(end.arguments, {'force': false});
    expect(find.text('DISTRACTING TIME'), findsOneWidget); // back on Today
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Go quiet strict: cannot end early, Today returns to it', (
    tester,
  ) async {
    await boot(tester);
    await tapText(tester, 'Go quiet');
    final strict = find.ancestor(
      of: find.text('Strict mode'),
      matching: find.byType(SwitchRow),
    );
    await tester.tap(
      find.descendant(of: strict, matching: find.byType(USwitch)),
    );
    await tester.pumpAndSettle();
    await tapText(tester, 'Start');
    expect(
      find.textContaining('Strict mode · no unlocks till'),
      findsOneWidget,
    );

    await holdToEnd(tester);
    expect(calls.where((c) => c.method == 'endFocus'), isEmpty);
    expect(find.text('GOING QUIET'), findsOneWidget);

    // Leave with system back, then Go quiet on Today reopens the session.
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.pop();
    await tester.pumpAndSettle();
    await tapText(tester, 'Go quiet');
    expect(find.text('GOING QUIET'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Go quiet that ended in the background is cleared on Today', (
    tester,
  ) async {
    await boot(tester);
    await tapText(tester, 'Go quiet');
    await tapText(tester, 'Start');
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.pop();
    await tester.pumpAndSettle();

    // The engine finished the session while Unloud was away.
    focus = {'running': false};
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

    await tapText(tester, 'Go quiet');
    expect(find.text('Go quiet'), findsWidgets);
    expect(find.text('Start'), findsOneWidget); // setup, not a stale timer
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Insights: week and month from the engine, receipt', (
    tester,
  ) async {
    await boot(tester);
    await tapText(tester, 'Insights');
    // Last 7 days at 40m = 4h 40m, previous week 60m a day = 7h.
    expect(find.text('distracting time, last 7 days'), findsOneWidget);
    expect(find.text('4h 40m'), findsOneWidget);
    expect(find.textContaining('vs the week before'), findsOneWidget);
    expect(find.text("TODAY'S RECEIPT"), findsOneWidget);
    expect(find.text('Opens blocked'), findsOneWidget);
    expect(find.text('Share receipt'), findsOneWidget);

    await tapText(tester, 'Month');
    expect(find.text('distracting time, last 30 days'), findsOneWidget);
    expect(find.text('20h 00m'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Settings: every row is there and Blocking check opens', (
    tester,
  ) async {
    await boot(tester);
    await tester.tap(iconButton('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsWidgets);
    for (final row in [
      'Restore purchases',
      'Manage subscription',
      'Keep Unloud running',
      'Blocking check',
      'Privacy policy',
      'Delete account',
    ]) {
      await tester.ensureVisible(find.text(row));
      expect(find.text(row), findsOneWidget);
    }
    await tapText(tester, 'Blocking check');
    expect(find.text('Usage access'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
