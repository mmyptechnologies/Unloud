import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/format.dart';
import '../../core/theme/unloud_theme.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/choice_widgets.dart';
import '../../core/ui/rings.dart';
import '../../core/ui/rows.dart';
import '../../core/ui/screen.dart';
import '../../core/ui/u_icon.dart';
import '../../data/fake_data.dart';
import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';

/// Go quiet setup: presets 25/50/90 + custom (5–180), strict toggle, label.
class FocusSetupScreen extends ConsumerStatefulWidget {
  const FocusSetupScreen({super.key});

  @override
  ConsumerState<FocusSetupScreen> createState() => _FocusSetupScreenState();
}

class _FocusSetupScreenState extends ConsumerState<FocusSetupScreen> {
  static const _presets = [25, 50, 90];
  int _minutes = 50;
  bool _custom = false;
  bool _strict = false;
  late final TextEditingController _label = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_label.text.isEmpty) {
      _label.text = AppLocalizations.of(context).focusDefaultLabel;
    }
  }

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
          TitleRow(title: l10n.focusSetupTitle),
          const SizedBox(height: USpace.sm),
          Text(
            l10n.focusSetupBody,
            style: UText.body.copyWith(color: UColors.muted),
          ),
          const SizedBox(height: USpace.section),
          SectionLabel(l10n.focusLength),
          const SizedBox(height: USpace.md),
          ChipGroup(
            children: [
              for (final m in _presets)
                ChipToggle(
                  label: l10n.minuteChip(m),
                  semanticLabel: l10n.minutesShort(m),
                  selected: !_custom && _minutes == m,
                  onTap: () => setState(() {
                    _custom = false;
                    _minutes = m;
                  }),
                ),
              ChipToggle(
                label: l10n.focusCustom,
                selected: _custom,
                onTap: () => setState(() => _custom = true),
              ),
            ],
          ),
          if (_custom) ...[
            const SizedBox(height: USpace.lg),
            MinuteStepper(
              value: _minutes,
              min: 5,
              max: 180,
              onChanged: (v) => setState(() => _minutes = v),
            ),
          ],
          const SizedBox(height: USpace.section),
          SectionLabel(l10n.focusLabel),
          const SizedBox(height: USpace.sm),
          TextField(
            controller: _label,
            style: UText.bodyLarge.copyWith(color: UColors.ink),
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: USpace.md),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: UColors.hairline),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: UColors.ink),
              ),
            ),
          ),
          const SizedBox(height: USpace.md),
          SwitchRow(
            title: l10n.strictMode,
            subtitle: l10n.focusStrictSub,
            monoSubtitle: false,
            value: _strict,
            onChanged: (v) => setState(() => _strict = v),
          ),
        ],
        bottom: [
          PrimaryButton(
            label: l10n.focusStart,
            onPressed: () {
              ref
                  .read(focusProvider.notifier)
                  .start(
                    label: _label.text.trim().isEmpty
                        ? l10n.focusDefaultLabel
                        : _label.text.trim(),
                    minutes: _minutes,
                    strict: _strict,
                  );
              context.pushReplacement(Routes.focusRunning);
            },
          ),
        ],
      ),
    );
  }
}

/// − value + stepper used for custom focus length and daily limits.
class MinuteStepper extends StatelessWidget {
  const MinuteStepper({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.step = 5,
  });

  final int value;
  final int min;
  final int max;
  final int step;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      value: l10n.minutesShort(value),
      increasedValue: l10n.minutesShort((value + step).clamp(min, max)),
      decreasedValue: l10n.minutesShort((value - step).clamp(min, max)),
      onIncrease: value < max ? () => onChanged(value + step) : null,
      onDecrease: value > min ? () => onChanged(value - step) : null,
      child: Row(
        children: [
          UIconButton(
            icon: UIcons.minus,
            outlined: true,
            size: USize.iconSm,
            label: l10n.decrease,
            onPressed: value > min ? () => onChanged(value - step) : null,
          ),
          Expanded(
            child: ExcludeSemantics(
              child: Text(
                l10n.minutesShort(value),
                textAlign: TextAlign.center,
                style: UText.timer.copyWith(color: UColors.ink),
              ),
            ),
          ),
          UIconButton(
            icon: UIcons.plus,
            outlined: true,
            size: USize.iconSm,
            label: l10n.increase,
            onPressed: value < max ? () => onChanged(value + step) : null,
          ),
        ],
      ),
    );
  }
}

/// Screen 05: running session. Quiet mode, so dark.
class FocusRunningScreen extends ConsumerStatefulWidget {
  const FocusRunningScreen({super.key});

  @override
  ConsumerState<FocusRunningScreen> createState() => _FocusRunningState();
}

class _FocusRunningState extends ConsumerState<FocusRunningScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final s = ref.read(focusProvider);
      if (s == null) return;
      if (!ref.read(clockProvider)().isBefore(s.endsAt)) {
        _finish(completed: true);
      } else {
        setState(() {});
      }
    });
  }

  void _finish({required bool completed}) {
    final s = ref.read(focusProvider);
    ref.read(focusProvider.notifier).end();
    if (!mounted) return;
    if (completed && s != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).focusDone(s.minutes)),
        ),
      );
    }
    context.canPop() ? context.pop() : context.go(Routes.today);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = ref.watch(focusProvider);
    final rules = ref.watch(rulesProvider);
    if (s == null) return const SizedBox.shrink();
    final now = ref.watch(clockProvider)();
    final total = s.minutes * 60;
    final left = s.endsAt.difference(now).inSeconds.clamp(0, total);
    final apps = rules.loudApps;
    final shown = apps.take(4).toList();

    return Theme(
      data: unloudQuietTheme(),
      child: Scaffold(
        backgroundColor: UColors.darkBg,
        body: UScreen(
          top: [
            Text(
              l10n.goingQuiet.toUpperCase(),
              style: UText.mono12Caps.copyWith(color: UColors.darkMuted),
            ),
            const SizedBox(height: 6),
            Text(s.label, style: UText.title.copyWith(color: UColors.darkText)),
          ],
          middle: [
            Center(
              child: ProgressRing(
                progress: 1 - left / total,
                child: Semantics(
                  liveRegion: false,
                  label:
                      '${formatCountdown(left)} ${l10n.focusOf(formatCountdown(total))}',
                  excludeSemantics: true,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        formatCountdown(left),
                        style: UText.timer.copyWith(color: UColors.darkText),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.focusOf(formatCountdown(total)),
                        style: UText.mono13.copyWith(color: UColors.darkMuted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: USpace.section),
            Center(
              child: SizedBox(
                height: 32,
                width:
                    32.0 + 24 * (shown.length + (apps.length > 4 ? 1 : 0) - 1),
                child: Stack(
                  children: [
                    for (var i = 0; i < shown.length; i++)
                      Positioned(
                        left: i * 24.0,
                        child: AppCircle(
                          label: FakeData.labelOf(shown[i]),
                          size: 32,
                          borderColor: UColors.darkBg,
                        ),
                      ),
                    if (apps.length > 4)
                      Positioned(
                        left: 4 * 24.0,
                        child: AppCircle(
                          label: '+${apps.length - 4}',
                          fullLabel: true,
                          size: 32,
                          borderColor: UColors.darkBg,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: USpace.md),
            Text(
              l10n.focusSilenced(apps.length),
              textAlign: TextAlign.center,
              style: UText.caption.copyWith(color: UColors.darkMuted),
            ),
          ],
          bottom: [
            HoldButton(
              label: l10n.holdToEnd,
              semanticAction: l10n.holdToEndAction,
              onCompleted: s.strict ? null : () => _finish(completed: false),
            ),
            if (s.strict)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const UIcon(UIcons.lock, size: 13, color: UColors.darkMuted),
                  const SizedBox(width: USpace.sm),
                  Flexible(
                    child: Text(
                      l10n.focusStrictLine(
                        formatClock(s.endsAt.hour * 60 + s.endsAt.minute),
                      ),
                      style: UText.mono12.copyWith(color: UColors.darkMuted),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
