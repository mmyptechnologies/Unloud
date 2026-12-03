import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/format.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/data_widgets.dart';
import '../../core/ui/u_icon.dart';
import '../../data/fake_data.dart';
import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';
import 'noise_ring.dart';

/// Screen 03: noise ring, today's stats, loud apps vs limits, Go quiet.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(clockProvider)();
    final stats = ref.watch(todayStatsProvider);
    final rules = ref.watch(rulesProvider);
    final noise = ref.watch(noiseProvider);
    final left = rules.budgetMinutes - stats.loudMinutes;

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
                  label: FakeData.labelOf(p),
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
