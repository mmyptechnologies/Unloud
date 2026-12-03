import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/unloud_theme.dart';

/// Line icons from the design HTML, drawn on a 24×24 grid with a 1.8 stroke.
enum UIcons {
  back,
  close,
  plus,
  chevron,
  check,
  lock,
  share,
  gear,
  today,
  rules,
  insights,
  goQuiet,
  block,
  moon,
  timer,
  benefitBars,
  minus,
}

class UIcon extends StatelessWidget {
  const UIcon(this.icon, {super.key, this.size = USize.icon, this.color});

  final UIcons icon;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? UPalette.of(context).fg;
    return ExcludeSemantics(
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: 1,
        heightFactor: 1,
        child: SizedBox.square(
          dimension: size,
          child: CustomPaint(painter: _UIconPainter(icon, c)),
        ),
      ),
    );
  }
}

class _UIconPainter extends CustomPainter {
  _UIconPainter(this.icon, this.color);

  final UIcons icon;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = icon == UIcons.check ? 3 : 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;

    void line(double x1, double y1, double x2, double y2) =>
        canvas.drawLine(Offset(x1, y1), Offset(x2, y2), stroke);
    void poly(List<double> pts) {
      final p = Path()..moveTo(pts[0], pts[1]);
      for (var i = 2; i < pts.length; i += 2) {
        p.lineTo(pts[i], pts[i + 1]);
      }
      canvas.drawPath(p, stroke);
    }

    void circle(double x, double y, double r) =>
        canvas.drawCircle(Offset(x, y), r, stroke);

    switch (icon) {
      case UIcons.back:
        poly([15, 5, 8, 12, 15, 19]);
      case UIcons.close:
        line(6, 6, 18, 18);
        line(18, 6, 6, 18);
      case UIcons.plus:
        line(12, 5, 12, 19);
        line(5, 12, 19, 12);
      case UIcons.minus:
        line(5, 12, 19, 12);
      case UIcons.chevron:
        poly([9, 6, 15, 12, 9, 18]);
      case UIcons.check:
        poly([5, 12.5, 9.5, 17, 19, 7.5]);
      case UIcons.lock:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(5, 11, 14, 9),
            const Radius.circular(2),
          ),
          stroke,
        );
        final p = Path()
          ..moveTo(8, 11)
          ..lineTo(8, 8)
          ..arcToPoint(const Offset(16, 8), radius: const Radius.circular(4))
          ..lineTo(16, 11);
        canvas.drawPath(p, stroke);
      case UIcons.share:
        line(12, 15, 12, 4);
        poly([8, 8, 12, 4, 16, 8]);
        poly([5, 13, 5, 19, 19, 19, 19, 13]);
      case UIcons.gear:
        circle(12, 12, 3);
        circle(12, 12, 7);
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          line(
            12 + 7 * math.cos(a),
            12 + 7 * math.sin(a),
            12 + 9.5 * math.cos(a),
            12 + 9.5 * math.sin(a),
          );
        }
      case UIcons.today:
        circle(12, 12, 8);
      case UIcons.rules:
        line(4, 7, 14, 7);
        line(18, 7, 20, 7);
        line(4, 17, 8, 17);
        line(12, 17, 20, 17);
        circle(16, 7, 2);
        circle(10, 17, 2);
      case UIcons.insights:
        line(5, 19, 5, 12);
        line(10, 19, 10, 6);
        line(15, 19, 15, 10);
        line(20, 19, 20, 14);
      case UIcons.benefitBars:
        line(4, 18, 4, 11);
        line(9, 18, 9, 6);
        line(14, 18, 14, 9);
        line(19, 18, 19, 14);
      case UIcons.goQuiet:
        line(5, 9, 5, 15);
        line(9, 7, 9, 17);
        line(13, 10, 13, 14);
        canvas.drawCircle(const Offset(18, 12), 1.5, fill);
      case UIcons.block:
        circle(12, 12, 8.5);
        line(6, 6, 18, 18);
      case UIcons.moon:
        final p = Path()
          ..moveTo(19, 14.5)
          ..arcToPoint(const Offset(9.5, 5), radius: const Radius.circular(7.5))
          ..arcToPoint(
            const Offset(19, 14.5),
            radius: const Radius.circular(7.5),
            largeArc: true,
            clockwise: false,
          )
          ..close();
        canvas.drawPath(p, stroke);
      case UIcons.timer:
        circle(12, 13, 7.5);
        poly([12, 9, 12, 13, 14.5, 15]);
        line(10, 3, 14, 3);
    }
  }

  @override
  bool shouldRepaint(_UIconPainter old) =>
      old.icon != icon || old.color != color;
}

/// A 44×44 icon button with a semantic label.
class UIconButton extends StatelessWidget {
  const UIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.size = USize.icon,
    this.outlined = false,
  });

  final UIcons icon;
  final String label;
  final VoidCallback? onPressed;
  final double size;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final p = UPalette.of(context);
    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: InkResponse(
          onTap: onPressed,
          radius: USpace.minTouch / 2,
          child: Container(
            width: USpace.minTouch,
            height: USpace.minTouch,
            alignment: Alignment.center,
            decoration: outlined
                ? BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: p.line),
                  )
                : null,
            child: UIcon(icon, size: size, color: p.fg),
          ),
        ),
      ),
    );
  }
}
