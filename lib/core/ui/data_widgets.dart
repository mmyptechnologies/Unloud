import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/unloud_theme.dart';

/// Value + mono caps label.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.value,
    required this.label,
    this.valueColor,
  });

  final String value;
  final String label;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final p = UPalette.of(context);
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: UText.metric.copyWith(color: valueColor ?? p.fg)),
          const SizedBox(height: USpace.xs),
          Text(
            label.toUpperCase(),
            style: UText.label.copyWith(color: p.muted),
          ),
        ],
      ),
    );
  }
}

/// Three stat tiles between hairlines.
class StatRow extends StatelessWidget {
  const StatRow({super.key, required this.tiles});

  final List<StatTile> tiles;

  @override
  Widget build(BuildContext context) {
    final line = BorderSide(color: UPalette.of(context).line);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: Border(top: line, bottom: line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) const SizedBox(width: USpace.md),
            Expanded(child: tiles[i]),
          ],
        ],
      ),
    );
  }
}

/// App name, `used / limit`, and a 4 px bar that turns loud at ≥ 90 %.
class UsageBar extends StatelessWidget {
  const UsageBar({
    super.key,
    required this.label,
    required this.usedText,
    required this.limitText,
    required this.fraction,
  });

  final String label;
  final String usedText;
  final String limitText;

  /// used / limit, may exceed 1.
  final double fraction;

  bool get isNearLimit => fraction >= 0.9;

  @override
  Widget build(BuildContext context) {
    final p = UPalette.of(context);
    final color = isNearLimit ? UColors.loud : p.fg;
    return Semantics(
      label: '$label, $usedText of $limitText',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: UText.body.copyWith(color: p.fg, height: 1.2),
                ),
              ),
              Text(
                '$usedText / $limitText',
                style: UText.mono12.copyWith(color: color),
              ),
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(URadius.bar),
            child: SizedBox(
              height: 4,
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: ColoredBox(color: UColors.track),
                  ),
                  FractionallySizedBox(
                    widthFactor: fraction.clamp(0, 1),
                    heightFactor: 1,
                    child: ColoredBox(color: color),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Week/month style bar chart: bars with rounded tops, labels underneath.
class BarChart extends StatelessWidget {
  const BarChart({
    super.key,
    required this.values,
    required this.labels,
    required this.semanticLabel,
    this.highlightLast = true,
    this.gap = 10,
  });

  final List<double> values;
  final List<String> labels;
  final String semanticLabel;
  final bool highlightLast;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final p = UPalette.of(context);
    final maxV = values.fold<double>(0, math.max);
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: USize.chartHeight,
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: p.line)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < values.length; i++) ...[
                  if (i > 0) SizedBox(width: gap),
                  Expanded(
                    child: Container(
                      height: maxV == 0
                          ? 0
                          : (USize.chartHeight - 8) * values[i] / maxV,
                      decoration: BoxDecoration(
                        color: highlightLast && i == values.length - 1
                            ? p.fg
                            : UColors.switchOff,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(URadius.chartBar),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (labels.isNotEmpty) ...[
            const SizedBox(height: USpace.sm),
            Row(
              children: [
                for (var i = 0; i < labels.length; i++) ...[
                  if (i > 0) SizedBox(width: gap),
                  Expanded(
                    child: Text(
                      labels[i],
                      textAlign: TextAlign.center,
                      style: UText.mono11.copyWith(
                        color: i == labels.length - 1 ? p.fg : p.muted,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// White receipt card: header, dotted-leader lines, dashed rule, total.
class Receipt extends StatelessWidget {
  const Receipt({
    super.key,
    required this.title,
    required this.date,
    required this.lines,
    required this.totalLabel,
    required this.totalValue,
  });

  final String title;
  final String date;
  final List<(String, String)> lines;
  final String totalLabel;
  final String totalValue;

  @override
  Widget build(BuildContext context) {
    final style = UText.mono13.copyWith(color: UColors.ink);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: UColors.surface,
        borderRadius: BorderRadius.circular(URadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  style: UText.label.copyWith(color: UColors.muted),
                ),
              ),
              Text(
                date.toUpperCase(),
                style: UText.label.copyWith(color: UColors.muted),
              ),
            ],
          ),
          const SizedBox(height: USpace.md),
          for (final (name, value) in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: USpace.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 200),
                    child: Text(
                      name,
                      style: style,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Expanded(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(8, 0, 8, 4),
                      child: _DottedLine(),
                    ),
                  ),
                  Text(value, style: style),
                ],
              ),
            ),
          const SizedBox(height: USpace.xs),
          const _DottedLine(dash: 4, gap: 3, color: UColors.switchOff),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  totalLabel.toUpperCase(),
                  style: UText.mono15Medium.copyWith(color: UColors.ink),
                ),
              ),
              Text(
                totalValue,
                style: UText.mono15Medium.copyWith(color: UColors.ink),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DottedLine extends StatelessWidget {
  const _DottedLine({
    this.dash = 1,
    this.gap = 2,
    this.color = UColors.radioOff,
  });

  final double dash;
  final double gap;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(double.infinity, 1),
    painter: _DottedPainter(dash, gap, color),
  );
}

class _DottedPainter extends CustomPainter {
  _DottedPainter(this.dash, this.gap, this.color);

  final double dash;
  final double gap;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var x = 0.0; x < size.width; x += dash + gap) {
      canvas.drawRect(Rect.fromLTWH(x, 0, dash, 1), paint);
    }
  }

  @override
  bool shouldRepaint(_DottedPainter old) =>
      old.dash != dash || old.gap != gap || old.color != color;
}
