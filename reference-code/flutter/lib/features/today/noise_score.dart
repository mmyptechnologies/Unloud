// Reference implementation of the Unloud noise score (docs/01-product-spec.md).
// Pure Dart, no Flutter imports — unit-test it.
import 'dart:math' as math;

class UsageInterval {
  const UsageInterval(this.package, this.start, this.end);
  final String package;
  final DateTime start;
  final DateTime end;
}

enum NoiseLevel { silent, calm, murmur, loud, deafening }

extension NoiseLevelLabel on NoiseLevel {
  String get label => switch (this) {
    NoiseLevel.silent => 'Silent',
    NoiseLevel.calm => 'Calm',
    NoiseLevel.murmur => 'Murmur',
    NoiseLevel.loud => 'Loud',
    NoiseLevel.deafening => 'Deafening',
  };
}

class NoiseResult {
  const NoiseResult(this.value, this.weightedMinutes);
  final int value; // 0..100, shown as "dB"
  final double weightedMinutes;

  NoiseLevel get level {
    if (value <= 20) return NoiseLevel.silent;
    if (value <= 40) return NoiseLevel.calm;
    if (value <= 60) return NoiseLevel.murmur;
    if (value <= 80) return NoiseLevel.loud;
    return NoiseLevel.deafening;
  }

  bool get isLoud => value > 60;
}

/// Half-life of two hours, expressed per minute.
const double _halfLifeMinutes = 120;
final double _k = math.ln2 / _halfLifeMinutes;

/// [intervals]: today's foreground intervals of loud apps (already clipped to today, merged).
/// [dailyLimitsMinutes]: limits of the user's loud apps; empty → 60 minute budget.
NoiseResult computeNoise({
  required List<UsageInterval> intervals,
  required Map<String, int> dailyLimitsMinutes,
  required DateTime now,
}) {
  final budget = dailyLimitsMinutes.isEmpty
      ? 60.0
      : dailyLimitsMinutes.values.fold<int>(0, (a, b) => a + b).toDouble();

  var weighted = 0.0;
  for (final i in intervals) {
    final end = i.end.isAfter(now) ? now : i.end;
    if (!end.isAfter(i.start)) continue;
    final ageEnd =
        now.difference(end).inSeconds / 60.0; // minutes since interval ended
    final ageStart =
        now.difference(i.start).inSeconds / 60.0; // minutes since it started
    // ∫ e^{-k·age} d(age) from ageEnd to ageStart, in minutes
    weighted += (math.exp(-_k * ageEnd) - math.exp(-_k * ageStart)) / _k;
  }

  final value = (100 * weighted / math.max(budget, 1)).round().clamp(0, 100);
  return NoiseResult(value, weighted);
}

// Sanity checks for unit tests:
//  • 90 min ending now, budget 90  → weighted ≈ 70.2, value 78 (Loud)
//  • no intervals                   → 0 (Silent)
//  • 60 min that ended 6 h ago, budget 90 → weighted ≈ 6.3 (value 7, Silent)
