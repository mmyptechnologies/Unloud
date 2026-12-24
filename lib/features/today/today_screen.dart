import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/format.dart';
import '../../core/platform/blocker_channel.dart';
import '../../core/platform/blocker_provider.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/data_widgets.dart';
import '../../core/ui/u_icon.dart';
import '../../data/device.dart';
import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';
import '../growth/challenges_provider.dart';
import '../growth/growth_model.dart';
import 'motivational_carousel.dart';
import 'noise_ring.dart';

/// Screen 03: noise ring, today's stats, loud apps vs limits, Go quiet.
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  late final AppLifecycleListener _life;
  Timer? _timer;
  BlockerPermissions? _perms;

  @override
  void initState() {
    super.initState();
    // Refresh on resume and every 60 s while visible (docs/01, Today).
    _life = AppLifecycleListener(onResume: _refresh);
    _timer = Timer.periodic(const Duration(seconds: 60), (_) => _refresh());
    _checkPermissions();
  }

  @override
  void dispose() {
    _life.dispose();
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    await ref.read(todayProvider.notifier).refresh();
    // Go quiet may have ended while Unloud was in the background.
    await ref.read(focusProvider.notifier).restore();
    await _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    if (!ref.read(deviceDataProvider) || ref.read(isIosProvider)) return;
    final ch = ref.read(blockerChannelProvider);
    var p = await ch.permissions();
    // Self-heal: the phone may have stopped the engine (battery savers on
    // OnePlus, Xiaomi, …). Start it again whenever Today is shown.
    if (p.canBlock &&
        !p.serviceRunning &&
        ref.read(rulesProvider).loudApps.isNotEmpty) {
      await ref.read(rulesProvider.notifier).syncAndStart();
      await Future<void>.delayed(const Duration(seconds: 1));
      p = await ch.permissions();
    }
    if (mounted) setState(() => _perms = p);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(clockProvider)();
    final stats = ref.watch(todayStatsProvider);
    final rules = ref.watch(rulesProvider);
    final noise = ref.watch(noiseProvider);
    final growth = ref.watch(growthProvider);
    final left = rules.budgetMinutes - stats.loudMinutes;
    final reclaimed = TimeReclaimedStats.fromDailyMinutes(
      left > 0 ? left : defaultReclaimedDailyMinutes,
    );

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          USpace.screenX,
          USpace.screenTop - 24,
          USpace.screenX,
          USpace.xxl,
        ),
        children: [
          SizedBox(
            height: USpace.minTouch,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    formatDayHeader(now),
                    style: UText.mono12Caps.copyWith(color: UColors.muted),
                  ),
                ),
                _StreakPill(text: l10n.quietDays(stats.streakDays)),
                Transform.translate(
                  offset: const Offset(10, 0),
                  child: UIconButton(
                    icon: UIcons.gear,
                    size: 20,
                    label: l10n.settingsTooltip,
                    onPressed: () => context.push(Routes.settings),
                  ),
                ),
              ],
            ),
          ),
          if (_perms case final p? when !p.canBlock) ...[
            const SizedBox(height: USpace.sm),
            _BlockingOff(
              text: l10n.blockingOff,
              action: l10n.fixPermissions,
              onFix: () => ref
                  .read(blockerChannelProvider)
                  .openSettings(p.usageAccess ? 'overlay' : 'usage'),
            ),
          ] else if (_perms case final p?
              when !p.serviceRunning &&
                  ref.watch(rulesProvider).loudApps.isNotEmpty) ...[
            const SizedBox(height: USpace.sm),
            _BlockingOff(
              text: l10n.engineStopped,
              action: l10n.engineStoppedAction,
              onFix: () => context.push(Routes.blockingCheck),
            ),
          ],
          const SizedBox(height: USpace.xs),
          Center(child: NoiseRing(noise: noise)),
          const SizedBox(height: USpace.sm),
          Text(
            l10n.noiseCaption,
            textAlign: TextAlign.center,
            style: UText.caption.copyWith(color: UColors.muted),
          ),
          const SizedBox(height: USpace.lg),
          StatRow(
            tiles: [
              StatTile(
                value: formatMinutes(stats.loudMinutes),
                label: l10n.statLoudTime,
              ),
              StatTile(value: '${stats.pickups}', label: l10n.statPickups),
              StatTile(
                value: formatMinutes(left),
                label: l10n.statLeftToday,
                valueColor: left > 0 ? UColors.calm : UColors.loud,
              ),
            ],
          ),
          const SizedBox(height: USpace.lg),
          Text(
            l10n.loudAppsToday,
            style: UText.smallMedium.copyWith(color: UColors.muted),
          ),
          const SizedBox(height: 10),
          for (final p in rules.loudApps)
            if (rules.limits[p] case final limit?)
              Padding(
                padding: const EdgeInsets.only(bottom: USpace.md),
                child: UsageBar(
                  label: ref.watch(appLabelProvider(p)),
                  usedText: formatMinutes(stats.perApp[p] ?? 0),
                  limitText: formatMinutes(limit),
                  fraction: (stats.perApp[p] ?? 0) / limit,
                ),
              ),
          const SizedBox(height: 6),
          PrimaryButton(
            label: l10n.goQuiet,
            icon: UIcons.goQuiet,
            compact: true,
            onPressed: () => context.push(
              ref.read(focusProvider) == null
                  ? Routes.focusSetup
                  : Routes.focusRunning,
            ),
          ),
          const SizedBox(height: USpace.xl),
          InkWell(
            borderRadius: BorderRadius.circular(URadius.card),
            onTap: () => context.push(Routes.challenges),
            child: Container(
              padding: const EdgeInsets.all(USpace.lg),
              decoration: BoxDecoration(
                color: UColors.chip,
                borderRadius: BorderRadius.circular(URadius.card),
                border: Border.all(color: UColors.hairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Level ${growth.level} · ${growth.levelTitle}',
                          style: UText.body.copyWith(
                            fontWeight: FontWeight.w600,
                            color: UColors.ink,
                          ),
                        ),
                      ),
                      Text(
                        '${growth.streakDays}d streak',
                        style: UText.mono12.copyWith(color: UColors.calm),
                      ),
                    ],
                  ),
                  const SizedBox(height: USpace.xs),
                  Text(
                    'Daily challenges · ${growth.completedToday.length}/${growth.unlockedChallenges.length} done today',
                    style: UText.small.copyWith(color: UColors.muted),
                  ),
                  const SizedBox(height: USpace.sm),
                  Text(
                    'On track to reclaim ${reclaimed.yearlyHours.round()}h/yr (~${reclaimed.yearlyDays.round()} days) — ${reclaimed.yearlyWorkouts} workouts or ${reclaimed.yearlyBooks} books.',
                    style: UText.small.copyWith(color: UColors.calm),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: USpace.lg),
          const MotivationalCarousel(),
          const SizedBox(height: USpace.lg),
          Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: 'Workout & study',
                  onPressed: () => context.push(Routes.routines),
                ),
              ),
              const SizedBox(width: USpace.sm),
              Expanded(
                child: SecondaryButton(
                  label: 'Screen-time analysis',
                  onPressed: () => context.push(Routes.screenTime),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StreakPill extends StatelessWidget {
  const _StreakPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: USpace.md),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: UColors.hairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: UColors.calm,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: USpace.sm),
          Text(text, style: UText.small.copyWith(color: UColors.ink)),
        ],
      ),
    );
  }
}

/// Shown when the engine can't block because a permission was turned off.
class _BlockingOff extends StatelessWidget {
  const _BlockingOff({
    required this.text,
    required this.action,
    required this.onFix,
  });

  final String text;
  final String action;
  final VoidCallback onFix;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        USpace.lg,
        USpace.xs,
        USpace.xs,
        USpace.xs,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(URadius.card),
        border: Border.all(color: UColors.loud),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(text, style: UText.small.copyWith(color: UColors.ink)),
          ),
          TextLink(label: action, onPressed: onFix),
        ],
      ),
    );
  }
}
