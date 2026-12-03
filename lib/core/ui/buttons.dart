import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/unloud_theme.dart';
import 'u_icon.dart';

/// Filled pill button: ink on paper, paper on dark.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final UIcons? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = UPalette.of(context);
    final enabled = onPressed != null;
    final bg = enabled ? p.fg : p.line;
    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: bg,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: compact ? USize.buttonCompact : USize.buttonPrimary,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: USpace.xl),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    UIcon(icon!, size: USize.iconSm, color: p.bg),
                    const SizedBox(width: 10),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: UText.bodyLarge.copyWith(color: p.bg),
                    ),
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

/// Outlined pill button with a hairline border.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = USize.buttonSecondary,
  });

  final String label;
  final VoidCallback? onPressed;
  final UIcons? icon;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = UPalette.of(context);
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: Material(
        color: Colors.transparent,
        shape: StadiumBorder(side: BorderSide(color: p.line)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: USpace.xl),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    UIcon(icon!, size: USize.iconSm - 2, color: p.fg),
                    const SizedBox(width: USpace.sm),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: UText.body.copyWith(color: p.fg, height: 1.2),
                    ),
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

/// A secondary button that fills left to right while pressed and fires
/// [onCompleted] after [duration]. Releasing early cancels.
class HoldButton extends StatefulWidget {
  const HoldButton({
    super.key,
    required this.label,
    required this.semanticAction,
    required this.onCompleted,
    this.duration = UMotion.hold,
  });

  final String label;

  /// Finishes "Hold for 3 seconds to …", e.g. "open Instagram for 5 minutes".
  final String semanticAction;
  final VoidCallback? onCompleted;
  final Duration duration;

  @override
  State<HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<HoldButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  )..addStatusListener(_onStatus);

  void _onStatus(AnimationStatus s) {
    if (s == AnimationStatus.completed) {
      HapticFeedback.mediumImpact();
      widget.onCompleted?.call();
      _c.reset();
    }
  }

  void _start() {
    if (widget.onCompleted == null) return;
    _c.forward(from: 0);
  }

  void _cancel() {
    if (_c.isAnimating) _c.animateBack(0, duration: UMotion.ui);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = UPalette.of(context);
    final seconds = widget.duration.inSeconds;
    return Semantics(
      button: true,
      enabled: widget.onCompleted != null,
      label: 'Hold for $seconds seconds to ${widget.semanticAction}',
      // Screen readers can't hold: a double-tap completes the action.
      onTap: widget.onCompleted,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: (_) => _start(),
        onTapUp: (_) => _cancel(),
        onTapCancel: _cancel,
        child: Container(
          constraints: const BoxConstraints(minHeight: USize.buttonSecondary),
          decoration: ShapeDecoration(
            shape: StadiumBorder(side: BorderSide(color: p.line)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (_, _) => FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: _c.value,
                    child: ColoredBox(color: p.raised),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: USpace.xl,
                  vertical: USpace.md,
                ),
                child: Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  style: UText.body.copyWith(
                    color: widget.onCompleted == null ? p.muted : p.fg,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small text link (Restore, Terms, Privacy) with a 44 px touch target.
class TextLink extends StatelessWidget {
  const TextLink({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final p = UPalette.of(context);
    return Semantics(
      link: true,
      child: InkWell(
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: USpace.minTouch,
            minWidth: USpace.minTouch,
          ),
          child: Align(
            widthFactor: 1,
            child: Text(
              label,
              style: UText.small.copyWith(
                color: p.fg,
                decoration: TextDecoration.underline,
                decorationColor: p.fg,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
