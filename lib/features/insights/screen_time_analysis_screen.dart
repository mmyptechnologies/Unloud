import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/format.dart';
import '../../core/platform/blocker_provider.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/choice_widgets.dart';
import '../../core/ui/rows.dart';
import '../../core/ui/screen.dart';
import '../../core/ui/u_icon.dart';
import '../../data/device.dart';
import '../../data/providers.dart';
import 'savings_analyzer.dart';

/// Comprehensive Screen-Time Analysis & Savings Dashboard (real device data only).
class ScreenTimeAnalysisScreen extends ConsumerStatefulWidget {
  const ScreenTimeAnalysisScreen({super.key});

  @override
  ConsumerState<ScreenTimeAnalysisScreen> createState() =>
      _ScreenTimeAnalysisScreenState();
}

class _ScreenTimeAnalysisScreenState
    extends ConsumerState<ScreenTimeAnalysisScreen> {
  int _reductionMinutes = 60;
  bool _permissionGranted = true;

  @override
  void initState() {
    super.initState();
    _checkPermission();
  }

  Future<void> _checkPermission() async {
    if (!ref.read(deviceDataProvider)) return;
    final p = await ref.read(blockerChannelProvider).permissions();
    if (mounted) {
      setState(() => _permissionGranted = p.usageAccess);
    }
  }

  Future<void> _requestPermission() async {
    final ch = ref.read(blockerChannelProvider);
    if (ref.read(isIosProvider)) {
      final ok = await ch.requestAuthorization();
      if (mounted) setState(() => _permissionGranted = ok);
    } else {
      await ch.openSettings('usage');
    }
  }

  @override
  Widget build(BuildContext context) {
    final stats = ref.watch(todayStatsProvider);
    final rules = ref.watch(rulesProvider);
    final isIos = ref.watch(isIosProvider);
    final deviceMode = ref.watch(deviceDataProvider);

    final actualMinutes =
        (deviceMode && !_permissionGranted) ? null : stats.loudMinutes;
    final proj = SavingsProjection.fromReduction(_reductionMinutes);
    final insight = buildScreenTimeInsight(
      actualDailyMinutes: actualMinutes,
      reductionMinutes: _reductionMinutes,
    );

    final goalRatio = rules.budgetMinutes > 0
        ? (stats.loudMinutes / rules.budgetMinutes).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            USpace.screenX,
            USpace.lg,
            USpace.screenX,
            USpace.section,
          ),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Transform.translate(
                offset: const Offset(-10, 0),
                child: UIconButton(
                  icon: UIcons.back,
                  label: 'Back',
                  onPressed: () => context.pop(),
                ),
              ),
            ),
            const SizedBox(height: USpace.lg),
            const TitleRow(title: 'Screen-time analysis'),
            const SizedBox(height: USpace.xs),
            Text(
              'Understand where your time goes and see what you can gain back.',
              style: UText.body.copyWith(color: UColors.muted),
            ),
            const SizedBox(height: USpace.xl),
            if (deviceMode && !_permissionGranted) ...[
              Container(
                padding: const EdgeInsets.all(USpace.lg),
                decoration: BoxDecoration(
                  color: UColors.loud.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(URadius.card),
                  border: Border.all(
                    color: UColors.loud.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isIos
                          ? 'Screen Time access needed'
                          : 'Usage access needed',
                      style: UText.body.copyWith(
                        fontWeight: FontWeight.w600,
                        color: UColors.ink,
                      ),
                    ),
                    const SizedBox(height: USpace.xs),
                    Text(
                      'We need device usage permission to show your real daily screen time and app breakdown. Your data never leaves your phone.',
                      style: UText.small.copyWith(color: UColors.muted),
                    ),
                    const SizedBox(height: USpace.md),
                    PrimaryButton(
                      label: 'Continue',
                      onPressed: _requestPermission,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: USpace.xl),
            ],
            // Daily summary card
            Container(
              padding: const EdgeInsets.all(USpace.lg),
              decoration: BoxDecoration(
                color: UColors.chip,
                borderRadius: BorderRadius.circular(URadius.card),
                border: Border.all(color: UColors.hairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "TODAY'S DISTRACTING TIME",
                    style: UText.mono12Caps.copyWith(color: UColors.muted),
                  ),
                  const SizedBox(height: USpace.xs),
                  Text(
                    actualMinutes == null
                        ? '—'
                        : formatDuration(actualMinutes),
                    style: UText.headline.copyWith(color: UColors.ink),
                  ),
                  const SizedBox(height: USpace.sm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(URadius.pill),
                    child: LinearProgressIndicator(
                      value: actualMinutes == null ? 0 : goalRatio,
                      minHeight: 8,
                      backgroundColor: UColors.hairline,
                      valueColor: AlwaysStoppedAnimation(
                        goalRatio >= 1 ? UColors.loud : UColors.calm,
                      ),
                    ),
                  ),
                  const SizedBox(height: USpace.xs),
                  Text(
                    'Daily limit goal: ${formatDuration(rules.budgetMinutes)} · Blocks shown today: ${stats.blocksToday}',
                    style: UText.mono12.copyWith(color: UColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: USpace.xl),
            // Actionable savings analysis
            const SectionLabel('What you could save'),
            const SizedBox(height: USpace.sm),
            ChipGroup(
              children: [
                for (final m in const [30, 60, 120])
                  ChipToggle(
                    label: m == 30 ? '30m/day' : '${m ~/ 60}h/day',
                    selected: _reductionMinutes == m,
                    onTap: () => setState(() => _reductionMinutes = m),
                  ),
              ],
            ),
            const SizedBox(height: USpace.md),
            Container(
              padding: const EdgeInsets.all(USpace.lg),
              decoration: BoxDecoration(
                color: UColors.calm.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(URadius.card),
                border: Border.all(color: UColors.calm.withValues(alpha: 0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    insight,
                    style: UText.body.copyWith(
                      fontWeight: FontWeight.w600,
                      color: UColors.ink,
                    ),
                  ),
                  const SizedBox(height: USpace.sm),
                  Text(
                    'Weekly saved: ${proj.weeklyHoursSaved.toStringAsFixed(1)}h · Yearly saved: ${proj.yearlyHoursSaved.round()}h (~${proj.yearlyDaysSaved.round()} days)',
                    style: UText.mono12.copyWith(color: UColors.calm),
                  ),
                  const SizedBox(height: USpace.xs),
                  Text(
                    'Enough for ${proj.yearlyWorkouts} workouts, ${proj.yearlyBooks} books, or ${proj.yearlyCourses} courses.',
                    style: UText.small.copyWith(color: UColors.muted),
                  ),
                ],
              ),
            ),
            if (stats.byApp.isNotEmpty && actualMinutes != null) ...[
              const SizedBox(height: USpace.xxl),
              const SectionLabel('Most distracting apps today'),
              const SizedBox(height: USpace.sm),
              HairlineList(
                children: [
                  for (final entry in (stats.byApp.entries.toList()
                        ..sort((a, b) => b.value.compareTo(a.value))))
                    ValueRow(
                      title: ref.watch(appLabelProvider(entry.key)),
                      value: formatDuration(entry.value),
                      onTap: () => context.push('/rules/limit/${entry.key}'),
                    ),
                ],
              ),
            ],
            const SizedBox(height: USpace.xxl),
            const SectionLabel('Privacy promise'),
            const SizedBox(height: USpace.xs),
            Text(
              'All app usage and screen-time statistics are processed locally on your device and are never uploaded to our servers.',
              style: UText.small.copyWith(color: UColors.muted),
            ),
            const SizedBox(height: USpace.lg),
            SecondaryButton(
              label: 'Open daily challenges',
              onPressed: () => context.push(Routes.challenges),
            ),
          ],
        ),
      ),
    );
  }
}
