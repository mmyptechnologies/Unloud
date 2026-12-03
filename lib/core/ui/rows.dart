import 'package:material_ui/material_ui.dart';

import '../theme/unloud_theme.dart';
import 'u_icon.dart';

/// Letter avatar for an app. Real icons are a v1.1 opt-in.
class AppCircle extends StatelessWidget {
  const AppCircle({
    super.key,
    required this.label,
    this.size = USize.appCircle,
    this.borderColor,
    this.fullLabel = false,
  });

  final String label;

  /// Show [label] as is (e.g. "+2") instead of its first letter.
  final bool fullLabel;
  final double size;

  /// Used by the overlapping avatar stack on the focus screen.
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final p = UPalette.of(context);
    final letter = fullLabel
        ? label
        : label.isEmpty
        ? '?'
        : label.characters.first.toUpperCase();
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: p.raised,
          shape: BoxShape.circle,
          border: borderColor == null
              ? null
              : Border.all(color: borderColor!, width: 2),
        ),
        child: Text(
          letter,
          style: UText.circleLetter.copyWith(
            color: p.fg,
            fontSize: UText.circleLetter.fontSize! * size / USize.appCircle,
          ),
        ),
      ),
    );
  }
}

/// Mono caps label above a list, e.g. QUIET HOURS.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text.toUpperCase(),
        style: UText.label.copyWith(color: UPalette.of(context).muted),
      ),
    );
  }
}

/// A list whose rows are separated by hairlines, with a top hairline.
class HairlineList extends StatelessWidget {
  const HairlineList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final line = BorderSide(color: UPalette.of(context).line);
    return DecoratedBox(
      decoration: BoxDecoration(border: Border(top: line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final c in children)
            DecoratedBox(
              decoration: BoxDecoration(border: Border(bottom: line)),
              child: c,
            ),
        ],
      ),
    );
  }
}

/// Selectable app row: circle, name, usage, round check.
class SelectRow extends StatelessWidget {
  const SelectRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = UPalette.of(context);
    return Semantics(
      checked: selected,
      button: true,
      label: '$title, $subtitle',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => onChanged(!selected),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: USize.listRow),
          child: Row(
            children: [
              AppCircle(label: title),
              const SizedBox(width: 14),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: USpace.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title, style: UText.bodyLarge.copyWith(color: p.fg)),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: UText.mono12.copyWith(color: p.muted),
                      ),
                    ],
                  ),
                ),
              ),
              _RoundCheck(selected: selected),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundCheck extends StatelessWidget {
  const _RoundCheck({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final p = UPalette.of(context);
    return AnimatedContainer(
      duration: UMotion.ui,
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? p.fg : Colors.transparent,
        border: selected
            ? null
            : Border.all(color: UColors.radioOff, width: 1.5),
      ),
      child: selected ? UIcon(UIcons.check, size: 14, color: p.bg) : null,
    );
  }
}

/// The 44×26 toggle: calm when on, switchOff when off, white knob.
class USwitch extends StatelessWidget {
  const USwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      label: semanticLabel,
      enabled: onChanged != null,
      excludeSemantics: true,
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: SizedBox(
          width: USpace.minTouch,
          height: USpace.minTouch,
          child: Center(
            child: AnimatedContainer(
              duration: UMotion.ui,
              curve: UMotion.curve,
              width: USize.toggleW,
              height: USize.toggleH,
              padding: const EdgeInsets.all(3),
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              decoration: BoxDecoration(
                color: value ? UColors.calm : UColors.switchOff,
                borderRadius: BorderRadius.circular(URadius.toggle),
              ),
              child: Container(
                width: USize.knob,
                height: USize.knob,
                decoration: const BoxDecoration(
                  color: UColors.knob,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Title + mono subtitle with a switch on the right.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.onTap,
    this.monoSubtitle = true,
    this.height = USize.toggleRow,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  /// Tapping the text opens an editor (quiet-hours rows).
  final VoidCallback? onTap;
  final bool monoSubtitle;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = UPalette.of(context);
    final text = Padding(
      padding: const EdgeInsets.symmetric(vertical: USpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: UText.bodyMedium.copyWith(color: p.fg)),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: (monoSubtitle ? UText.mono12 : UText.small).copyWith(
              color: p.muted,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: height),
      child: Row(
        children: [
          Expanded(
            child: onTap == null
                ? text
                : Semantics(
                    button: true,
                    hint: 'Edit',
                    child: InkWell(
                      onTap: onTap,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: text,
                      ),
                    ),
                  ),
          ),
          USwitch(value: value, onChanged: onChanged, semanticLabel: title),
        ],
      ),
    );
  }
}

/// Compact row: title, mono value, chevron.
class ValueRow extends StatelessWidget {
  const ValueRow({
    super.key,
    required this.title,
    this.value,
    this.subtitle,
    required this.onTap,
    this.titleColor,
    this.showChevron = true,
  });

  final String title;
  final String? value;
  final String? subtitle;
  final VoidCallback? onTap;
  final Color? titleColor;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final p = UPalette.of(context);
    return Semantics(
      button: onTap != null,
      label: [title, ?value].join(', '),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: subtitle == null
                ? USize.listRowCompact
                : USize.toggleRow - 4,
          ),
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: USpace.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style:
                            (subtitle == null
                                    ? UText.body.copyWith(height: 1.2)
                                    : UText.bodyMedium)
                                .copyWith(color: titleColor ?? p.fg),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          subtitle!,
                          style: UText.small.copyWith(
                            color: p.muted,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (value != null) ...[
                const SizedBox(width: 10),
                // Long values (Blocking check) wrap instead of overflowing.
                Flexible(
                  child: Text(
                    value!,
                    textAlign: TextAlign.end,
                    style: UText.mono13.copyWith(color: p.fg),
                  ),
                ),
              ],
              if (showChevron) ...[
                const SizedBox(width: 10),
                UIcon(UIcons.chevron, size: 16, color: p.muted),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
