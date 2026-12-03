import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/unloud_theme.dart';

/// Breathing circle: inner circle scales 0.85 ↔ 1.0 over 4 s, label
/// alternates between [inhaleLabel] and [exhaleLabel].
class BreathCircle extends StatefulWidget {
  const BreathCircle({
    super.key,
    required this.inhaleLabel,
    required this.exhaleLabel,
  });

  final String inhaleLabel;
  final String exhaleLabel;

  @override
  State<BreathCircle> createState() => _BreathCircleState();
}

class _BreathCircleState extends State<BreathCircle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: UMotion.breath,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (UMotion.reduced(context)) {
      _c.stop();
      _c.value = 1;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: USize.breath,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = Curves.easeInOut.transform(_c.value);
          final inhaling =
              _c.status == AnimationStatus.forward ||
              _c.status == AnimationStatus.completed;
          return Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size.square(USize.breath),
                painter: _BreathPainter(0.85 + 0.15 * t),
              ),
              Semantics(
                liveRegion: true,
                child: Text(
                  inhaling ? widget.inhaleLabel : widget.exhaleLabel,
                  style: UText.caption.copyWith(color: UColors.darkText),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BreathPainter extends CustomPainter {
  _BreathPainter(this.scale);

  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 150;
    final c = size.center(Offset.zero);
    canvas.drawCircle(
      c,
      72 * s,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = UColors.darkLine,
    );
    final r = 50 * s * scale;
    canvas.drawCircle(c, r, Paint()..color = UColors.darkCalmFill);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = UColors.calm,
    );
  }

  @override
  bool shouldRepaint(_BreathPainter old) => old.scale != scale;
}

/// Focus progress ring: 2 px track, progress from 12 o'clock, round cap.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.progress,
    required this.child,
    this.size = USize.progressRing,
  });

  /// 0..1 of the session elapsed.
  final double progress;
  final Widget child;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _ProgressPainter(progress.clamp(0, 1)),
        child: Center(child: child),
      ),
    );
  }
}

class _ProgressPainter extends CustomPainter {
  _ProgressPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 260;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: 120 * s,
    );
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      base..color = UColors.darkRaised,
    );
    if (progress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        base..color = UColors.darkText,
      );
    }
  }

  @override
  bool shouldRepaint(_ProgressPainter old) => old.progress != progress;
}
