import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unloud/core/theme/unloud_theme.dart';
import 'package:unloud/features/growth/challenges_provider.dart';
import 'package:unloud/features/growth/challenges_screen.dart';
import 'package:unloud/features/growth/growth_model.dart';
import 'package:unloud/l10n/app_localizations.dart';

void main() {
  group('TimeReclaimedStats', () {
    test('converts 2h/day into 730h/yr and tangible outcomes', () {
      final stats = TimeReclaimedStats.fromDailyMinutes(120);
      expect(stats.weeklyHours, closeTo(14.0, 0.01));
      expect(stats.monthlyHours, closeTo(60.0, 0.01));
      expect(stats.yearlyHours, closeTo(730.0, 0.01));
      expect(stats.yearlyDays, closeTo(30.42, 0.05));
      expect(stats.yearlyWorkouts, 973);
      expect(stats.yearlyBooks, 121);
      expect(stats.yearlyCourses, 36);
    });
  });

  group('GrowthState & GrowthNotifier', () {
    test('calculates levels, unlocks, and badges', () {
      const s1 = GrowthState(xp: 0, streakDays: 0, totalCompleted: 0);
      expect(s1.level, 1);
      expect(s1.levelTitle, 'Starter');
      expect(s1.unlockedChallenges.length, 4);
      expect(s1.lockedChallenges.length, 8);

      const s2 = GrowthState(xp: 160, streakDays: 3, totalCompleted: 5);
      expect(s2.level, 2);
      expect(s2.levelTitle, 'Builder');
      expect(s2.unlockedChallenges.length, 8);
      expect(s2.badges.firstWhere((b) => b.id == 'first_win').unlocked, true);
      expect(s2.badges.firstWhere((b) => b.id == 'streak_3').unlocked, true);
      expect(s2.badges.firstWhere((b) => b.id == 'level_2').unlocked, true);
      expect(s2.badges.firstWhere((b) => b.id == 'streak_7').unlocked, false);
    });

    test('toggles challenge completion and tracks streak', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ch = allDailyChallenges.first;
      final day1 = DateTime(2026, 12, 24);
      final day2 = DateTime(2026, 12, 25);

      container.read(growthProvider.notifier).toggleChallenge(ch, now: day1);
      var state = container.read(growthProvider);
      expect(state.xp, ch.xp);
      expect(state.streakDays, 1);
      expect(state.totalCompleted, 1);

      // Next day increments streak
      container
          .read(growthProvider.notifier)
          .toggleChallenge(allDailyChallenges[1], now: day2);
      state = container.read(growthProvider);
      expect(state.streakDays, 2);
      expect(state.totalCompleted, 2);
    });
  });

  testWidgets('ChallengesScreen renders level, missions, and time value', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: unloudLightTheme(),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ChallengesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Daily challenges'), findsOneWidget);
    expect(find.text('Level 1 · Starter'), findsOneWidget);
    expect(find.text('Complete 30 push-ups'), findsOneWidget);
    expect(find.textContaining('730 hours a year'), findsOneWidget);
  });
}
