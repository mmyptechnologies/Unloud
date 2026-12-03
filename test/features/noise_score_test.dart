import 'package:flutter_test/flutter_test.dart';
import 'package:unloud/features/today/noise_score.dart';

void main() {
  final now = DateTime(2026, 12, 3, 18);
  const p = 'com.instagram.android';
  UsageInterval ago(int startMinAgo, int lengthMin) {
    final s = now.subtract(Duration(minutes: startMinAgo));
    return UsageInterval(p, s, s.add(Duration(minutes: lengthMin)));
  }

  const budget90 = {'a': 45, 'b': 30, 'c': 15};

  test('no intervals is silent', () {
    final r = computeNoise(
      intervals: const [],
      dailyLimitsMinutes: budget90,
      now: now,
    );
    expect(r.value, 0);
    expect(r.level, NoiseLevel.silent);
  });

  test('90 straight minutes ending now, budget 90 → 78 Loud', () {
    final r = computeNoise(
      intervals: [ago(90, 90)],
      dailyLimitsMinutes: budget90,
      now: now,
    );
    expect(r.weightedMinutes, closeTo(70.2, 0.2));
    expect(r.value, 78);
    expect(r.level, NoiseLevel.loud);
    expect(r.isLoud, isTrue);
  });

  test('60 minutes that ended 6 hours ago → 7 Silent', () {
    final r = computeNoise(
      intervals: [ago(420, 60)],
      dailyLimitsMinutes: budget90,
      now: now,
    );
    expect(r.weightedMinutes, closeTo(6.3, 0.2));
    expect(r.value, 7);
    expect(r.level, NoiseLevel.silent);
  });

  test('no limits uses a 60 minute budget', () {
    final r = computeNoise(
      intervals: [ago(60, 60)],
      dailyLimitsMinutes: const {},
      now: now,
    );
    // ∫ over the last hour ≈ 50.9 weighted minutes → 85.
    expect(r.value, 85);
    expect(r.level, NoiseLevel.deafening);
  });

  test('intervals in the future are clipped to now', () {
    final r = computeNoise(
      intervals: [UsageInterval(p, now, now.add(const Duration(hours: 1)))],
      dailyLimitsMinutes: budget90,
      now: now,
    );
    expect(r.value, 0);
  });

  test('clamps at 100', () {
    final r = computeNoise(
      intervals: [ago(600, 600)],
      dailyLimitsMinutes: const {'a': 5},
      now: now,
    );
    expect(r.value, 100);
  });

  test('level boundaries', () {
    NoiseLevel l(int v) => NoiseResult(v, 0).level;
    expect(l(20), NoiseLevel.silent);
    expect(l(21), NoiseLevel.calm);
    expect(l(40), NoiseLevel.calm);
    expect(l(41), NoiseLevel.murmur);
    expect(l(61), NoiseLevel.loud);
    expect(l(81), NoiseLevel.deafening);
  });
}
