import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/choice_widgets.dart';
import '../../core/ui/rows.dart';
import '../../core/ui/screen.dart';
import '../../core/ui/u_icon.dart';
import 'routines_provider.dart';

/// Dedicated Workout & Study reminder coach screen.
class RoutinesScreen extends ConsumerWidget {
  const RoutinesScreen({super.key});

  Future<void> _showAddDialog(BuildContext context, WidgetRef ref) async {
    final titleCtrl = TextEditingController();
    var kind = RoutineKind.workout;
    var hour = 7;
    var minute = 0;

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('New routine reminder'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ChipGroup(
                children: [
                  ChipToggle(
                    label: 'Workout',
                    selected: kind == RoutineKind.workout,
                    onTap: () => setState(() => kind = RoutineKind.workout),
                  ),
                  ChipToggle(
                    label: 'Study',
                    selected: kind == RoutineKind.study,
                    onTap: () => setState(() => kind = RoutineKind.study),
                  ),
                ],
              ),
              const SizedBox(height: USpace.md),
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(
                  labelText: kind == RoutineKind.workout
                      ? 'Workout name'
                      : 'Study subject',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: USpace.md),
              ValueRow(
                title: 'Reminder time',
                value: formatTimeRange(hour * 60 + minute, hour * 60 + minute)
                    .split('–')
                    .first
                    .trim(),
                onTap: () async {
                  final picked = await showTimePicker(
                    context: ctx,
                    initialTime: TimeOfDay(hour: hour, minute: minute),
                  );
                  if (picked != null) {
                    setState(() {
                      hour = picked.hour;
                      minute = picked.minute;
                    });
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );

    if (created == true) {
      final rawTitle = titleCtrl.text.trim();
      final title = rawTitle.isNotEmpty
          ? rawTitle
          : (kind == RoutineKind.workout ? 'Workout session' : 'Study session');
      ref.read(routinesProvider.notifier).addRoutine(
            RoutineReminder(
              id: '${kind.name}_${DateTime.now().millisecondsSinceEpoch}',
              kind: kind,
              title: title,
              minutesFromMidnight: hour * 60 + minute,
              durationMinutes: kind == RoutineKind.workout ? 45 : 60,
              days: const {1, 2, 3, 4, 5, 6},
              enabled: true,
            ),
          );
    }
    titleCtrl.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routines = ref.watch(routinesProvider);
    final notifier = ref.read(routinesProvider.notifier);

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
            TitleRow(
              title: 'Workout & study',
              trailing: UIconButton(
                icon: UIcons.plus,
                size: USize.iconSm,
                outlined: true,
                label: 'Add reminder',
                onPressed: () => _showAddDialog(context, ref),
              ),
            ),
            const SizedBox(height: USpace.xs),
            Text(
              'Plan your daily workout and study sessions with recurring reminders, snooze, and completion tracking.',
              style: UText.body.copyWith(color: UColors.muted),
            ),
            const SizedBox(height: USpace.xl),
            for (final r in routines) ...[
              Container(
                margin: const EdgeInsets.only(bottom: USpace.lg),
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
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${r.kind.label.toUpperCase()} · ${formatDays(r.days)}',
                                style: UText.mono12Caps.copyWith(
                                  color: UColors.calm,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                r.title,
                                style: UText.body.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: UColors.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: r.enabled,
                          onChanged: (v) => notifier.toggleEnabled(r.id, v),
                        ),
                      ],
                    ),
                    const SizedBox(height: USpace.xs),
                    Text(
                      '${formatTimeRange(r.minutesFromMidnight, (r.minutesFromMidnight + r.durationMinutes) % 1440)} · ${r.durationMinutes}m',
                      style: UText.mono12.copyWith(color: UColors.muted),
                    ),
                    if (r.snoozedUntilMinutes != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Snoozed until ${formatTimeRange(r.snoozedUntilMinutes!, r.snoozedUntilMinutes!).split('–').first.trim()}',
                        style: UText.small.copyWith(color: UColors.calm),
                      ),
                    ],
                    const SizedBox(height: USpace.sm),
                    Text(
                      r.coachMessage,
                      style: UText.small.copyWith(color: UColors.muted),
                    ),
                    const SizedBox(height: USpace.sm),
                    Text(
                      'Done: ${r.completedCount} · Missed: ${r.missedCount} · Today: ${r.todayStatus.name}',
                      style: UText.mono12.copyWith(color: UColors.ink),
                    ),
                    const SizedBox(height: USpace.md),
                    Wrap(
                      spacing: USpace.sm,
                      runSpacing: USpace.xs,
                      children: [
                        ChipToggle(
                          label: 'Mark done',
                          selected: r.todayStatus == RoutineStatus.completed,
                          onTap: () => notifier.markCompleted(r.id),
                        ),
                        ChipToggle(
                          label: 'Snooze 10m',
                          selected: false,
                          onTap: () {
                            notifier.snooze(r.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Reminder snoozed by 10 minutes.'),
                              ),
                            );
                          },
                        ),
                        ChipToggle(
                          label: 'Missed',
                          selected: r.todayStatus == RoutineStatus.missed,
                          onTap: () => notifier.markMissed(r.id),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            PrimaryButton(
              label: 'Add workout or study reminder',
              onPressed: () => _showAddDialog(context, ref),
            ),
          ],
        ),
      ),
    );
  }
}
