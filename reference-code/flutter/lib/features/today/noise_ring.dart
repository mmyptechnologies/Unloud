// Reference NoiseRing — port of the SVG in design/screens/html/03-today-noise-ring.html.
// Geometry is defined in a 220x220 box: hairline reference circle r=88, noisy path
// r(t) = 88 + A·(0.6·sin(7t+φ) + 0.35·sin(13t+1.3+φ) + 0.25·sin(23t+0.7+φ)), A = noise/100·15.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/theme/unloud_theme.dart';
import 'noise_score.dart';

class NoiseRing extends StatefulWidget {
  const NoiseRing({super.key, required this.noise, this.size = 200});

  final NoiseResult noise;
  final double size;

  @override
  State<NoiseRing> createState() => _NoiseRingState();
}

class _NoiseRingState extends State<NoiseRing>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _phase = 0;
  double _shownValue = 0;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _shownValue = widget.noise.value.toDouble();
    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    final target = widget.noise.value.toDouble();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    var changed = false;
    // Ease the amplitude towards the new value (~600 ms).
    if ((target - _shownValue).abs() > 0.05) {
      _shownValue += (target - _shownValue) * math.min(1, dt * 6);
      changed = true;
    } else if (_shownValue != target) {
      _shownValue = target;
      changed = true;
    }
    // Slow drift only when it is getting noisy and motion is allowed.
    if (!reduceMotion && target > 40) {
      _phase += dt * 0.2;
      changed = true;
    }
    if (changed) {
      setState(() {});
    } else {
      _ticker.stop(); // idle: don't keep scheduling frames (battery)
    }
  }

  @override
  void didUpdateWidget(NoiseRing old) {
    super.didUpdateWidget(old);
    if (!_ticker.isActive &&
        (old.noise.value != widget.noise.value || widget.noise.value > 40)) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.noise;
    final color = n.isLoud ? UColors.loud : UColors.ink;
    return Semantics(
      label: 'Noise ${n.value} decibels, ${n.level.label}',
      child: SizedBox.square(
        dimension: widget.size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size.square(widget.size),
              painter: _NoiseRingPainter(
                value: _shownValue,
                phase: _phase,
                color: color,
              ),
            ),
            ExcludeSemantics(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${n.value}',
                        style: UText.display.copyWith(color: UColors.ink),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'dB',
                        style: UText.mono13.copyWith(color: UColors.muted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    n.level.label,
                    style: UText.body.copyWith(
                      fontWeight: FontWeight.w500,
                      color: color,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoiseRingPainter extends CustomPainter {
  _NoiseRingPainter({
    required this.value,
    required this.phase,
    required this.color,
  });

  final double value; // 0..100
  final double phase;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 220; // design box is 220
    final c = Offset(size.width / 2, size.height / 2);
    const r0 = 88.0;
    final amp = value.clamp(0, 100) / 100 * 15;

    canvas.drawCircle(
      c,
      r0 * s,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = UColors.hairline,
    );

    const steps = 180;
    final path = Path();
    for (var i = 0; i <= steps; i++) {
      final t = i / steps * math.pi * 2;
      final r =
          r0 +
          amp *
              (0.6 * math.sin(7 * t + phase) +
                  0.35 * math.sin(13 * t + 1.3 + phase) +
                  0.25 * math.sin(23 * t + 0.7 + phase));
      final p = c + Offset(math.cos(t), math.sin(t)) * (r * s);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8 * s
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_NoiseRingPainter old) =>
      old.value != value || old.phase != phase || old.color != color;
}
