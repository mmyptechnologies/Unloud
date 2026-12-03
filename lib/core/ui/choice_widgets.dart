import 'package:material_ui/material_ui.dart';

import '../theme/unloud_theme.dart';

/// Pill chip, mono 14. Selected = filled (ink on light, paper on dark).
class ChipToggle extends StatelessWidget {
  const ChipToggle({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.semanticLabel,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = UPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: Material(
        color: selected ? p.fg : Colors.transparent,
        shape: StadiumBorder(side: BorderSide(color: selected ? p.fg : p.line)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: USize.chip,
              minWidth: USize.chip,
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: USpace.sm),
                child: Text(
                  label,
                  maxLines: 1,
                  style: UText.mono14.copyWith(color: selected ? p.bg : p.fg),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Row of equal-width chips (unlock minutes, focus presets, weekdays).
class ChipGroup extends StatelessWidget {
  const ChipGroup({super.key, required this.children, this.gap = USpace.sm});

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) SizedBox(width: gap),
          Expanded(child: children[i]),
        ],
      ],
    );
  }
}

/// Two-option segmented control (Week / Month).
class Segmented extends StatelessWidget {
  const Segmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<String> options;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: UColors.chip,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < options.length; i++)
            Semantics(
              button: true,
              selected: i == selected,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: Padding(
                  // Invisible padding keeps a 44 px tall target.
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: AnimatedContainer(
                    duration: UMotion.ui,
                    height: 30,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == selected
                          ? UColors.surface
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Text(
                      options[i],
                      style: UText.smallMedium.copyWith(color: UColors.ink),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Paywall plan card with a radio.
class PlanOption extends StatelessWidget {
  const PlanOption({
    super.key,
    required this.title,
    required this.subtitle,
    required this.price,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String price;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: '$title, $subtitle, $price',
      excludeSemantics: true,
      child: Material(
        color: selected ? UColors.surface : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(URadius.card),
          side: BorderSide(
            color: selected ? UColors.ink : UColors.hairline,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? UColors.ink : UColors.radioOff,
                        width: 1.5,
                      ),
                    ),
                    child: selected
                        ? Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              color: UColors.ink,
                              shape: BoxShape.circle,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: UText.bodyLarge.copyWith(color: UColors.ink),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          style: UText.small.copyWith(
                            color: UColors.muted,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: USpace.md),
                  Text(
                    price,
                    style: UText.mono16Medium.copyWith(color: UColors.ink),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
