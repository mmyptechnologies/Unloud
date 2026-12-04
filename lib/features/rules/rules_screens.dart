import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/format.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/choice_widgets.dart';
import '../../core/ui/rows.dart';
import '../../core/ui/screen.dart';
import '../../core/ui/u_icon.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';
import '../focus/focus_screens.dart' show MinuteStepper;

/// Blocked websites row is hidden in v1 (docs/01-product-spec.md).
const websiteBlocking = false;

/// Screen 06.
class RulesScreen extends ConsumerWidget {
  const RulesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final rules = ref.watch(rulesProvider);
    final notifier = ref.read(rulesProvider.notifier);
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
          TitleRow(
            title: l10n.rulesTitle,
            trailing: Transform.translate(
              offset: const Offset(6, 0),
              child: UIconButton(
                icon: UIcons.plus,
                size: USize.iconSm,
                outlined: true,
                label: l10n.newRule,
                onPressed: () => context.push('/rules/quiet/new'),
              ),
            ),
          ),
          const SizedBox(height: USpace.xl),
          SectionLabel(l10n.sectionQuietHours),
          const SizedBox(height: USpace.sm),
          HairlineList(
            children: [
              for (final r in rules.quietHours)
                SwitchRow(
                  title: r.name,
                  subtitle:
                      '${formatTimeRange(r.start, r.end)} · ${formatDays(r.days)}',
                  value: r.enabled,
                  onChanged: (v) => notifier.toggleRule(r.id, v),
                  onTap: () => context.push('/rules/quiet/${r.id}'),
                ),
            ],
          ),
          const SizedBox(height: USpace.xxl),
          SectionLabel(l10n.sectionDailyLimits),
          const SizedBox(height: USpace.sm),
          HairlineList(
            children: [
              for (final p in rules.loudApps)
                ValueRow(
                  title: ref.watch(appLabelProvider(p)),
                  value: l10n.minutesShort(rules.limits[p] ?? 15),
                  onTap: () => context.push('/rules/limit/$p'),
                ),
              ValueRow(
                title: l10n.changeLoudApps,
                onTap: () => context.push(Routes.editLoudApps),
              ),
            ],
          ),
          const SizedBox(height: USpace.xxl),
          SectionLabel(l10n.sectionProtection),
          const SizedBox(height: USpace.sm),
          HairlineList(
            children: [
              SwitchRow(
                title: l10n.strictMode,
                subtitle: l10n.strictModeSub,
                monoSubtitle: false,
                height: 52,
                value: rules.strict,
                onChanged: notifier.setStrict,
              ),
              if (websiteBlocking)
                ValueRow(title: 'Blocked websites', onTap: () {}),
            ],
          ),
        ],
      ),
    );
  }
}

/// Edit (or create, when [ruleId] is `new`) a quiet-hours rule.
class EditQuietHoursScreen extends ConsumerStatefulWidget {
  const EditQuietHoursScreen({super.key, required this.ruleId});

  final String ruleId;

  @override
  ConsumerState<EditQuietHoursScreen> createState() => _EditRuleState();
}

class _EditRuleState extends ConsumerState<EditQuietHoursScreen> {
  late QuietHoursRule _rule;
  late final TextEditingController _name;
  bool get _isNew => widget.ruleId == 'new';

  @override
  void initState() {
    super.initState();
    final existing = ref
        .read(rulesProvider)
        .quietHours
        .where((r) => r.id == widget.ruleId);
    _rule = existing.isNotEmpty
        ? existing.first
        : QuietHoursRule(
            id: 'r${DateTime.now().millisecondsSinceEpoch}',
            name: '',
            start: 21 * 60,
            end: 22 * 60,
            days: const {1, 2, 3, 4, 5, 6, 7},
            enabled: true,
          );
    _name = TextEditingController(text: _rule.name);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickTime({required bool start}) async {
    final current = start ? _rule.start : _rule.end;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked == null) return;
    final m = picked.hour * 60 + picked.minute;
    setState(
      () => _rule = start ? _rule.copyWith(start: m) : _rule.copyWith(end: m),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final letters = l10n.weekdayLetters.split(',');
    final names = l10n.weekdayNames.split(',');
    return Scaffold(
      body: UScreen(
        top: [
          Align(
            alignment: Alignment.centerLeft,
            child: Transform.translate(
              offset: const Offset(-10, 0),
              child: UIconButton(
                icon: UIcons.back,
                label: l10n.backLabel,
                onPressed: () => context.pop(),
              ),
            ),
          ),
          const SizedBox(height: USpace.lg),
          TitleRow(title: _isNew ? l10n.newRuleTitle : l10n.editRuleTitle),
          const SizedBox(height: USpace.xxl),
          SectionLabel(l10n.ruleName),
          const SizedBox(height: USpace.xs),
          TextField(
            controller: _name,
            style: UText.bodyLarge.copyWith(color: UColors.ink),
            decoration: InputDecoration(
              hintText: l10n.newRuleDefaultName,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: USpace.md),
              enabledBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: UColors.hairline),
              ),
              focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: UColors.ink),
              ),
            ),
          ),
          const SizedBox(height: USpace.xxl),
          HairlineList(
            children: [
              ValueRow(
                title: l10n.ruleStarts,
                value: formatClock(_rule.start),
                onTap: () => _pickTime(start: true),
              ),
              ValueRow(
                title: l10n.ruleEnds,
                value: formatClock(_rule.end),
                onTap: () => _pickTime(start: false),
              ),
              ValueRow(
                title: l10n.ruleApps,
                value: l10n.ruleAllLoudApps,
                showChevron: false,
                onTap: null,
              ),
            ],
          ),
          const SizedBox(height: USpace.xxl),
          SectionLabel(l10n.ruleDays),
          const SizedBox(height: USpace.md),
          ChipGroup(
            gap: 6,
            children: [
              for (var d = 1; d <= 7; d++)
                ChipToggle(
                  label: letters[d - 1],
                  semanticLabel: names[d - 1],
                  selected: _rule.days.contains(d),
                  onTap: () => setState(() {
                    final days = {..._rule.days};
                    days.contains(d) ? days.remove(d) : days.add(d);
                    _rule = _rule.copyWith(days: days);
                  }),
                ),
            ],
          ),
        ],
        bottom: [
          PrimaryButton(
            label: l10n.saveLabel,
            // Same start and end would block loud apps all day.
            onPressed: _rule.days.isEmpty || _rule.start == _rule.end
                ? null
                : () {
                    final name = _name.text.trim();
                    ref
                        .read(rulesProvider.notifier)
                        .upsertRule(
                          _rule.copyWith(
                            name: name.isEmpty ? l10n.newRuleDefaultName : name,
                          ),
                        );
                    context.pop();
                  },
          ),
          if (!_isNew)
            SecondaryButton(
              label: l10n.deleteRule,
              onPressed: () {
                ref.read(rulesProvider.notifier).deleteRule(_rule.id);
                context.pop();
              },
            ),
        ],
      ),
    );
  }
}

/// Minutes stepper 5–240, step 5.
class EditLimitScreen extends ConsumerStatefulWidget {
  const EditLimitScreen({super.key, required this.packageName});

  final String packageName;

  @override
  ConsumerState<EditLimitScreen> createState() => _EditLimitState();
}

class _EditLimitState extends ConsumerState<EditLimitScreen> {
  late int _minutes = ref.read(rulesProvider).limits[widget.packageName] ?? 15;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = ref.watch(appLabelProvider(widget.packageName));
    return Scaffold(
      body: UScreen(
        top: [
          Align(
            alignment: Alignment.centerLeft,
            child: Transform.translate(
              offset: const Offset(-10, 0),
              child: UIconButton(
                icon: UIcons.back,
                label: l10n.backLabel,
                onPressed: () => context.pop(),
              ),
            ),
          ),
          const SizedBox(height: USpace.lg),
          Row(
            children: [
              AppCircle(label: label),
              const SizedBox(width: USpace.md),
              Text(label, style: UText.bodyLarge.copyWith(color: UColors.ink)),
            ],
          ),
          const SizedBox(height: USpace.lg),
          TitleRow(title: l10n.editLimitTitle),
          const SizedBox(height: USpace.sm),
          Text(
            l10n.editLimitBody(_minutes, label),
            style: UText.body.copyWith(color: UColors.muted),
          ),
          const SizedBox(height: 40),
          MinuteStepper(
            value: _minutes,
            min: 5,
            max: 240,
            onChanged: (v) => setState(() => _minutes = v),
          ),
        ],
        bottom: [
          PrimaryButton(
            label: l10n.saveLabel,
            onPressed: () {
              ref
                  .read(rulesProvider.notifier)
                  .setLimit(widget.packageName, _minutes);
              context.pop();
            },
          ),
        ],
      ),
    );
  }
}
