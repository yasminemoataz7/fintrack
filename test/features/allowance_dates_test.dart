import 'package:fintrack/features/auth/logic/allowance_dates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 12, 3);

  test('day later this month', () {
    final next = nextAllowanceDate(today, 15);
    expect(next, DateTime.utc(2026, 12, 15));
    expect(daysUntil(today, next), 12);
  });

  test('day already passed → next month (and next year)', () {
    final next = nextAllowanceDate(today, 1);
    expect(next, DateTime.utc(2027, 1, 1));
    expect(daysUntil(today, next), 29);
  });

  test('today is allowance day → next month', () {
    expect(nextAllowanceDate(today, 3), DateTime.utc(2027, 1, 3));
  });

  test('day 31 in a short month uses the last day', () {
    expect(nextAllowanceDate(DateTime(2027, 2, 10), 31), DateTime.utc(2027, 2, 28));
  });
}
