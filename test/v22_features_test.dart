import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unloud/core/theme/unloud_theme.dart';
import 'package:unloud/core/ui/u_icon.dart';
import 'package:unloud/features/insights/savings_analyzer.dart';
import 'package:unloud/features/insights/screen_time_analysis_screen.dart';
import 'package:unloud/features/paywall/paywall_screen.dart';
import 'package:unloud/features/routines/routines_provider.dart';
import 'package:unloud/features/routines/routines_screen.dart';
import 'package:unloud/features/today/motivational_carousel.dart';
import 'package:unloud/l10n/app_localizations.dart';

Widget _wrap(Widget child) => ProviderScope(
      child: MaterialApp(
        theme: unloudLightTheme(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    );

void main() {
  testWidgets('PaywallScreen walks all 4 conversion steps on dismiss', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const PaywallScreen(source: 'test', countryCodeOverride: 'IN')),
    );
    await tester.pumpAndSettle();

    // Step 1: Main offer
    expect(find.text('Start 3-day free trial'), findsOneWidget);

    // Dismiss 1 -> Step 2 (₹15/day)
    await tester.tap(find.byType(UIconButton).first);
    await tester.pumpAndSettle();
    expect(find.text('Invest ~₹15/day in your future'), findsOneWidget);

    // Dismiss 2 -> Step 3 (₹99/mo one-time offer)
    await tester.tap(find.byType(UIconButton).first);
    await tester.pumpAndSettle();
    expect(find.text('One-time offer: ₹99 / month'), findsOneWidget);

    // Dismiss 3 -> Step 4 (3-day free trial)
    await tester.tap(find.byType(UIconButton).first);
    await tester.pumpAndSettle();
    expect(find.text('Try Unloud Pro free for 3 days'), findsOneWidget);
    expect(find.text('Continue with limited free mode'), findsOneWidget);
  });

  test('SavingsProjection and buildScreenTimeInsight are honest', () {
    final p60 = SavingsProjection.fromReduction(60);
    expect(p60.weeklyHoursSaved, closeTo(7.0, 0.01));
    expect(p60.yearlyHoursSaved, closeTo(365.0, 0.01));
    expect(p60.yearlyDaysSaved, closeTo(15.2, 0.1));

    expect(
      buildScreenTimeInsight(actualDailyMinutes: null, reductionMinutes: 60),
      contains('Grant screen-time access'),
    );
    expect(
      buildScreenTimeInsight(actualDailyMinutes: 300, reductionMinutes: 60),
      contains('365 extra hours'),
    );
  });

  test('RoutinesNotifier supports add, snooze, complete, miss', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);

    final notifier = c.read(routinesProvider.notifier);
    final first = c.read(routinesProvider).first;

    notifier.snooze(first.id, minutes: 10, now: DateTime(2026, 12, 24, 7, 0));
    expect(c.read(routinesProvider).first.snoozedUntilMinutes, 7 * 60 + 10);

    notifier.markCompleted(first.id, now: DateTime(2026, 12, 24, 7, 30));
    final afterDone = c.read(routinesProvider).first;
    expect(afterDone.todayStatus, RoutineStatus.completed);
    expect(afterDone.completedCount, 1);
    expect(afterDone.snoozedUntilMinutes, isNull);

    notifier.markMissed(first.id, now: DateTime(2026, 12, 24, 8, 0));
    expect(c.read(routinesProvider).first.missedCount, 1);
  });

  testWidgets('MotivationalCarousel renders cleanly', (tester) async {
    await tester.pumpWidget(
      _wrap(const Scaffold(body: MotivationalCarousel(autoRotate: false))),
    );
    await tester.pumpAndSettle();
    expect(find.text('SCROLL LESS'), findsOneWidget);
  });

  testWidgets('RoutinesScreen and ScreenTimeAnalysisScreen render', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const RoutinesScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Workout & study'), findsOneWidget);
    expect(find.text('Morning workout'), findsOneWidget);
    expect(find.text('Deep study session'), findsOneWidget);

    await tester.pumpWidget(_wrap(const ScreenTimeAnalysisScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Screen-time analysis'), findsOneWidget);
    expect(find.text('WHAT YOU COULD SAVE'), findsOneWidget);
    expect(find.text('30m/day'), findsOneWidget);
    expect(find.text('1h/day'), findsOneWidget);
    expect(find.text('2h/day'), findsOneWidget);
  });
}
