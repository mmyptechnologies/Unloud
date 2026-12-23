import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/unloud_theme.dart';
import '../../core/ui/choice_widgets.dart';
import '../../core/ui/rows.dart';
import '../../core/ui/screen.dart';
import '../../core/ui/u_icon.dart';
import 'challenges_provider.dart';
import 'growth_model.dart';

/// Interactive daily challenges, XP level progress, streaks, and badges.
class ChallengesScreen extends ConsumerStatefulWidget {
  const ChallengesScreen({super.key});

  @override
  ConsumerState<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends ConsumerState<ChallengesScreen> {
  ChallengeCategory? _filter;

  @override
  Widget build(BuildContext context) {
    final growth = ref.watch(growthProvider);
    final notifier = ref.read(growthProvider.notifier);
    final reclaimed = TimeReclaimedStats.fromDailyMinutes(
      defaultReclaimedDailyMinutes,
    );

    final unlocked = growth.unlockedChallenges
        .where((c) => _filter == null || c.category == _filter)
        .toList();
    final locked = growth.lockedChallenges
        .where((c) => _filter == null || c.category == _filter)
        .toList();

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
            const TitleRow(title: 'Daily challenges'),
            const SizedBox(height: USpace.xs),
            Text(
              coreVisionMessage,
              style: UText.body.copyWith(color: UColors.muted),
            ),
            const SizedBox(height: USpace.xl),
            // Level, XP & Streak card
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Level ${growth.level} · ${growth.levelTitle}',
                          style: UText.body.copyWith(fontWeight: FontWeight.w600, color: UColors.ink),
                        ),
                      ),
                      Text(
                        '${growth.streakDays}d streak',
                        style: UText.mono12.copyWith(color: UColors.calm),
                      ),
                    ],
                  ),
                  const SizedBox(height: USpace.sm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(URadius.pill),
                    child: LinearProgressIndicator(
                      value: growth.levelProgress,
                      minHeight: 8,
                      backgroundColor: UColors.hairline,
                      valueColor: const AlwaysStoppedAnimation(UColors.calm),
                    ),
                  ),
                  const SizedBox(height: USpace.xs),
                  Text(
                    '${growth.xpInCurrentLevel} / 150 XP to Level ${growth.level + 1} · ${growth.totalCompleted} completed',
                    style: UText.mono12.copyWith(color: UColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: USpace.xl),
            // Reclaimed time value card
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
                    'IF YOU SAVE 2H EVERY DAY',
                    style: UText.mono12Caps.copyWith(color: UColors.calm),
                  ),
                  const SizedBox(height: USpace.xs),
                  Text(
                    '${reclaimed.yearlyHours.round()} hours a year (~${reclaimed.yearlyDays.round()} full days)',
                    style: UText.body.copyWith(fontWeight: FontWeight.w600, color: UColors.ink),
                  ),
                  const SizedBox(height: USpace.xs),
                  Text(
                    'Enough for ${reclaimed.yearlyWorkouts} workouts, ${reclaimed.yearlyBooks} books, or ${reclaimed.yearlyCourses} courses.',
                    style: UText.small.copyWith(color: UColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: USpace.xl),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChipToggle(
                    label: 'All',
                    selected: _filter == null,
                    onTap: () => setState(() => _filter = null),
                  ),
                  const SizedBox(width: USpace.sm),
                  for (final cat in ChallengeCategory.values) ...[
                    ChipToggle(
                      label: cat.label,
                      selected: _filter == cat,
                      onTap: () => setState(() => _filter = cat),
                    ),
                    const SizedBox(width: USpace.sm),
                  ],
                ],
              ),
            ),
            const SizedBox(height: USpace.xl),
            const SectionLabel("Today's missions"),
            const SizedBox(height: USpace.sm),
            HairlineList(
              children: [
                for (final c in unlocked)
                  SwitchRow(
                    title: c.title,
                    subtitle: '${c.category.label} · +${c.xp} XP',
                    monoSubtitle: false,
                    height: 56,
                    value: growth.completedToday.contains(c.id),
                    onChanged: (_) => notifier.toggleChallenge(c),
                    onTap: () => notifier.toggleChallenge(c),
                  ),
              ],
            ),
            if (locked.isNotEmpty) ...[
              const SizedBox(height: USpace.xxl),
              const SectionLabel('Unlock as you level up'),
              const SizedBox(height: USpace.sm),
              HairlineList(
                children: [
                  for (final c in locked)
                    ValueRow(
                      title: c.title,
                      subtitle: '${c.category.label} · +${c.xp} XP',
                      value: 'Lvl ${c.unlockLevel}',
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Reach Level ${c.unlockLevel} to unlock "${c.title}".',
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ],
            const SizedBox(height: USpace.xxl),
            const SectionLabel('Badges & milestones'),
            const SizedBox(height: USpace.sm),
            HairlineList(
              children: [
                for (final b in growth.badges)
                  ValueRow(
                    title: b.title,
                    subtitle: b.description,
                    value: b.unlocked ? 'Unlocked' : 'Locked',
                    onTap: () {},
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
