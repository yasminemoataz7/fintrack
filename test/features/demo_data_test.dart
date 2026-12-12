import 'package:fintrack/features/categories/data/mock_category_repository.dart';
import 'package:fintrack/features/transactions/data/demo_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 12, 11);
  final data = demoTransactions(today);

  test('covers the 90 days before today, with no future dates', () {
    expect(data.first.occurredAt, DateTime(2026, 9, 12, 12));
    expect(data.last.occurredAt, DateTime(2026, 12, 10, 12));
  });

  test('every row fits its category and has a positive amount', () {
    final types = {for (final c in defaultCategories) c.id: c.type};
    for (final t in data) {
      expect(types[t.categoryId], t.type, reason: t.note);
      expect(t.amount, greaterThan(0));
    }
    expect(data.map((t) => t.id).toSet(), hasLength(data.length));
  });

  test('has an allowance each month and is the same on every call', () {
    expect(data.where((t) => t.categoryId == 'c-allowance'), hasLength(3));
    expect(
      demoTransactions(today).map((t) => t.toJson()).toList(),
      data.map((t) => t.toJson()).toList(),
    );
  });
}
