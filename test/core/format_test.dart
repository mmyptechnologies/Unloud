import 'package:flutter_test/flutter_test.dart';
import 'package:unloud/core/format.dart';

void main() {
  test('formatMinutes', () {
    expect(formatMinutes(0), '0m');
    expect(formatMinutes(42), '42m');
    expect(formatMinutes(72), '1h 12m');
    expect(formatMinutes(124), '2h 04m');
    expect(formatMinutes(-5), '0m');
  });

  test('formatMinutesDelta uses a real minus sign', () {
    expect(formatMinutesDelta(-130), '−2h 10m');
    expect(formatMinutesDelta(15), '+15m');
  });

  test('formatDayHeader and receipt date', () {
    final d = DateTime(2026, 12, 3);
    expect(formatDayHeader(d), 'THU · 3 DEC');
    expect(formatReceiptDate(d), 'THU 3 DEC');
  });

  test('time ranges match the rules design', () {
    expect(formatTimeRange(23 * 60, 7 * 60), '11:00 PM – 7:00 AM');
    expect(formatTimeRange(7 * 60, 9 * 60), '7:00 – 9:00 AM');
    expect(formatTimeRange(10 * 60, 13 * 60), '10:00 AM – 1:00 PM');
  });

  test('formatDays', () {
    expect(formatDays({1, 2, 3, 4, 5, 6, 7}), 'Daily');
    expect(formatDays({1, 2, 3, 4, 5, 6}), 'Mon–Sat');
    expect(formatDays({1, 2, 3, 4, 5}), 'Mon–Fri');
    expect(formatDays({6, 7}), 'Weekends');
    expect(formatDays({1, 3, 5}), 'Mon, Wed, Fri');
  });

  test('formatCountdown', () {
    expect(formatCountdown(24 * 60), '24:00');
    expect(formatCountdown(65), '01:05');
  });
}
