import 'package:flutter_test/flutter_test.dart';

import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/reports/data/forecast_models.dart';
import 'package:fintrack/features/reports/logic/spending_forecast.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';

void main() {
  var nextId = 0;

  AppTransaction expense(
    DateTime date,
    double amount, {
    String? categoryId = 'c-food',
  }) =>
      AppTransaction(
        id: 'e-${nextId++}',
        walletId: 'test-wallet',
        type: EntryType.expense,
        amount: amount,
        occurredAt: date,
        categoryId: categoryId,
      );

  AppTransaction income(DateTime date, double amount) => AppTransaction(
        id: 'i-${nextId++}',
        walletId: 'test-wallet',
        type: EntryType.income,
        amount: amount,
        occurredAt: date,
        categoryId: 'c-allowance',
      );

  /// One expense of [amount] at 10:00 on every day from [from] to [to].
  List<AppTransaction> daily(DateTime from, DateTime to, double amount) {
    final out = <AppTransaction>[];
    for (var d = from;
        !d.isAfter(to);
        d = DateTime(d.year, d.month, d.day + 1)) {
      out.add(expense(DateTime(d.year, d.month, d.day, 10), amount));
    }
    return out;
  }

  group('SpendingForecast.forMonth in progress', () {
    test('projects spent so far plus the daily average for the days left', () {
      final result = SpendingForecast.forMonth(
        month: DateTime(2026, 12),
        transactions: daily(DateTime(2026, 11, 1), DateTime(2026, 12, 15), 100),
        asOf: DateTime(2026, 12, 15, 12),
      );

      expect(result.status, ForecastStatus.inProgress);
      expect(result.spentInPiasters, 150000);
      expect(result.dailyRateInPiasters, 10000);
      expect(result.historyDays, 14);
      expect(result.daysInMonth, 31);
      expect(result.daysRemaining, 16);
      expect(result.projectedInPiasters, 310000);
      expect(result.projected, 3100);
      expect(result.budgetDifferenceInPiasters, isNull);
      expect(result.isOverBudget, isFalse);
    });

    test('matches the plan example: 4,200 EGP, 700 over budget', () {
      final result = SpendingForecast.forMonth(
        month: DateTime(2026, 11),
        transactions: daily(DateTime(2026, 10, 1), DateTime(2026, 11, 15), 140),
        asOf: DateTime(2026, 11, 15, 20),
        budgetLimit: 3500,
      );

      expect(result.projected, 4200);
      expect(result.budgetLimit, 3500);
      expect(result.budgetDifference, 700);
      expect(result.isOverBudget, isTrue);
    });

    test('budget under and exactly equal are not over budget', () {
      final txns = daily(DateTime(2026, 10, 1), DateTime(2026, 11, 15), 140);
      final asOf = DateTime(2026, 11, 15, 20);

      final under = SpendingForecast.forMonth(
        month: DateTime(2026, 11),
        transactions: txns,
        asOf: asOf,
        budgetLimit: 5000,
      );
      final equal = SpendingForecast.forMonth(
        month: DateTime(2026, 11),
        transactions: txns,
        asOf: asOf,
        budgetLimit: 4200,
      );

      expect(under.budgetDifference, -800);
      expect(under.isOverBudget, isFalse);
      expect(equal.budgetDifferenceInPiasters, 0);
      expect(equal.isOverBudget, isFalse);
    });

    test('the window reaches back into the previous month', () {
      final result = SpendingForecast.forMonth(
        month: DateTime(2026, 12),
        transactions: [
          ...daily(DateTime(2026, 11, 19), DateTime(2026, 11, 30), 70),
          expense(DateTime(2026, 12, 3, 9), 30),
        ],
        asOf: DateTime(2026, 12, 3, 12),
      );

      // Window Nov 19 – Dec 2 = 14 days, 12 × 70 = 840 → 60 a day.
      expect(result.historyDays, 14);
      expect(result.dailyRateInPiasters, 6000);
      expect(result.spentInPiasters, 3000);
      expect(result.daysRemaining, 28);
      expect(result.projected, 30 + 60 * 28);
    });

    test("today's spending counts as spent, not in the daily average", () {
      final result = SpendingForecast.forMonth(
        month: DateTime(2026, 12),
        transactions: [
          ...daily(DateTime(2026, 11, 1), DateTime(2026, 12, 14), 100),
          expense(DateTime(2026, 12, 15, 9), 1000),
        ],
        asOf: DateTime(2026, 12, 15, 12),
      );

      expect(result.dailyRate, 100);
      expect(result.spent, 2400);
      expect(result.projected, 2400 + 100 * 16);
    });

    test('recorded days with no spending count as zero, never below spent', () {
      final result = SpendingForecast.forMonth(
        month: DateTime(2026, 12),
        transactions: [
          income(DateTime(2026, 11, 1), 4500),
          expense(DateTime(2026, 12, 15, 9), 200),
        ],
        asOf: DateTime(2026, 12, 15, 12),
      );

      expect(result.status, ForecastStatus.inProgress);
      expect(result.dailyRateInPiasters, 0);
      expect(result.projected, 200);
    });

    test('ignores income, other categories and anything after asOf', () {
      final asOf = DateTime(2026, 12, 15, 12);
      final result = SpendingForecast.forMonth(
        month: DateTime(2026, 12),
        transactions: [
          ...daily(DateTime(2026, 11, 1), DateTime(2026, 12, 15), 100),
          income(DateTime(2026, 12, 10), 9000),
          expense(DateTime(2026, 12, 10, 10), 500, categoryId: 'c-rent'),
          expense(DateTime(2026, 12, 15, 18), 777),
          expense(DateTime(2026, 12, 20, 10), 888),
        ],
        asOf: asOf,
        categoryId: 'c-food',
      );

      expect(result.categoryId, 'c-food');
      expect(result.spent, 1500);
      expect(result.dailyRate, 100);
      expect(result.projected, 3100);
    });

    test('last day of the month projects exactly what was spent', () {
      final result = SpendingForecast.forMonth(
        month: DateTime(2026, 12),
        transactions: daily(DateTime(2026, 11, 1), DateTime(2026, 12, 31), 10),
        asOf: DateTime(2026, 12, 31, 23),
      );

      expect(result.daysRemaining, 0);
      expect(result.projectedInPiasters, result.spentInPiasters);
      expect(result.spent, 310);
    });

    test('handles a leap February', () {
      final result = SpendingForecast.forMonth(
        month: DateTime(2028, 2),
        transactions: daily(DateTime(2028, 1, 1), DateTime(2028, 2, 10), 20),
        asOf: DateTime(2028, 2, 10, 12),
      );

      expect(result.daysInMonth, 29);
      expect(result.daysRemaining, 19);
      expect(result.projected, 20 * 10 + 20 * 19);
    });

    test('keeps exact piasters', () {
      final result = SpendingForecast.forMonth(
        month: DateTime(2026, 12),
        transactions: [
          income(DateTime(2026, 11, 1), 1),
          expense(DateTime(2026, 12, 15, 8), 0.10),
          expense(DateTime(2026, 12, 15, 9), 0.20),
          expense(DateTime(2026, 12, 15, 10), 12.35),
        ],
        asOf: DateTime(2026, 12, 15, 12),
      );

      expect(result.spentInPiasters, 1265);
      expect(result.projectedInPiasters, 1265);
    });

    test('normalises a mid-month date to the first of the month', () {
      final result = SpendingForecast.forMonth(
        month: DateTime(2026, 12, 17, 15),
        transactions: daily(DateTime(2026, 11, 1), DateTime(2026, 12, 15), 100),
        asOf: DateTime(2026, 12, 15, 12),
      );

      expect(result.month, DateTime(2026, 12));
      expect(result.projected, 3100);
    });
  });

  group('SpendingForecast.forMonth not enough data', () {
    test('fewer than 7 days of history gives no projection', () {
      final result = SpendingForecast.forMonth(
        month: DateTime(2026, 12),
        transactions:
            daily(DateTime(2026, 12, 10), DateTime(2026, 12, 15), 100),
        asOf: DateTime(2026, 12, 15, 12),
        budgetLimit: 1000,
      );

      expect(result.status, ForecastStatus.insufficientData);
      expect(result.historyDays, 5);
      expect(result.spent, 600);
      expect(result.projectedInPiasters, isNull);
      expect(result.hasProjection, isFalse);
      expect(result.budgetDifferenceInPiasters, isNull);
      expect(result.isOverBudget, isFalse);
    });

    test('exactly 7 days of history is enough', () {
      final result = SpendingForecast.forMonth(
        month: DateTime(2026, 12),
        transactions: daily(DateTime(2026, 12, 8), DateTime(2026, 12, 15), 100),
        asOf: DateTime(2026, 12, 15, 12),
      );

      expect(result.status, ForecastStatus.inProgress);
      expect(result.historyDays, 7);
      expect(result.projected, 800 + 100 * 16);
    });

    test('no transactions at all', () {
      final result = SpendingForecast.forMonth(
        month: DateTime(2026, 12),
        transactions: const [],
        asOf: DateTime(2026, 12, 15, 12),
      );

      expect(result.status, ForecastStatus.insufficientData);
      expect(result.spentInPiasters, 0);
      expect(result.historyDays, 0);
    });
  });

  group('SpendingForecast.forMonth other months', () {
    test('a finished month returns its actual total', () {
      final result = SpendingForecast.forMonth(
        month: DateTime(2026, 12),
        transactions: [
          ...daily(DateTime(2026, 12, 1), DateTime(2026, 12, 31), 100),
          expense(DateTime(2027, 1, 2, 10), 999),
        ],
        asOf: DateTime(2027, 1, 5),
        budgetLimit: 3000,
      );

      expect(result.status, ForecastStatus.complete);
      expect(result.spent, 3100);
      expect(result.projected, 3100);
      expect(result.budgetDifference, 100);
      expect(result.isOverBudget, isTrue);
    });

    test('a month that has not started has no projection', () {
      final result = SpendingForecast.forMonth(
        month: DateTime(2027, 1),
        transactions: daily(DateTime(2026, 11, 1), DateTime(2026, 12, 15), 100),
        asOf: DateTime(2026, 12, 15, 12),
        budgetLimit: 2000,
      );

      expect(result.status, ForecastStatus.upcoming);
      expect(result.spentInPiasters, 0);
      expect(result.projectedInPiasters, isNull);
      expect(result.budgetDifferenceInPiasters, isNull);
    });
  });

  group('SpendingForecast.forNextMonth', () {
    test('averages the complete months and ignores the current one', () {
      final result = SpendingForecast.forNextMonth(
        transactions: [
          income(DateTime(2026, 10, 1), 8000),
          expense(DateTime(2026, 10, 5), 1200),
          expense(DateTime(2026, 10, 15), 800),
          expense(DateTime(2026, 11, 5), 1500),
          expense(DateTime(2026, 11, 10), 1000),
          expense(DateTime(2026, 11, 20), 500),
          expense(DateTime(2026, 12, 14), 2500),
        ],
        asOf: DateTime(2026, 12, 14, 20),
      );

      expect(result.month, DateTime(2027, 1));
      expect(result.history.map((m) => m.month), [
        DateTime(2026, 10),
        DateTime(2026, 11),
      ]);
      expect(result.history.map((m) => m.amount), [2000, 3000]);
      expect(result.projected, 2500);
    });

    test('uses at most the last 3 months, oldest first', () {
      final result = SpendingForecast.forNextMonth(
        transactions: [
          expense(DateTime(2026, 8, 1), 9000),
          expense(DateTime(2026, 9, 3), 3000),
          expense(DateTime(2026, 10, 3), 2000),
          expense(DateTime(2026, 11, 3), 2500),
        ],
        asOf: DateTime(2026, 12, 10),
      );

      expect(result.history.map((m) => m.month), [
        DateTime(2026, 9),
        DateTime(2026, 10),
        DateTime(2026, 11),
      ]);
      expect(result.projected, 2500);
    });

    test('a month the records only partly cover is not used', () {
      final result = SpendingForecast.forNextMonth(
        transactions: [
          expense(DateTime(2026, 10, 15), 400),
          expense(DateTime(2026, 11, 3), 2500),
        ],
        asOf: DateTime(2026, 12, 10),
        budgetLimit: 2000,
      );

      expect(result.history.map((m) => m.month), [DateTime(2026, 11)]);
      expect(result.hasProjection, isFalse);
      expect(result.projectedInPiasters, isNull);
      expect(result.budgetDifferenceInPiasters, isNull);
    });

    test('a covered month with no spending counts as zero', () {
      final result = SpendingForecast.forNextMonth(
        transactions: [
          income(DateTime(2026, 10, 1), 4500),
          expense(DateTime(2026, 11, 3), 3000),
        ],
        asOf: DateTime(2026, 12, 10),
      );

      expect(result.history.map((m) => m.amount), [0, 3000]);
      expect(result.projected, 1500);
    });

    test('compares with next month budget', () {
      final txns = [
        expense(DateTime(2026, 10, 1), 2000),
        expense(DateTime(2026, 11, 1), 3000),
      ];
      final over = SpendingForecast.forNextMonth(
        transactions: txns,
        asOf: DateTime(2026, 12, 10),
        budgetLimit: 2000,
      );
      final under = SpendingForecast.forNextMonth(
        transactions: txns,
        asOf: DateTime(2026, 12, 10),
        budgetLimit: 3000,
      );

      expect(over.budgetDifference, 500);
      expect(over.isOverBudget, isTrue);
      expect(under.budgetDifference, -500);
      expect(under.isOverBudget, isFalse);
    });

    test('filters by category and ignores income and future dates', () {
      final result = SpendingForecast.forNextMonth(
        transactions: [
          expense(DateTime(2026, 10, 1), 600),
          expense(DateTime(2026, 10, 2), 1500, categoryId: 'c-rent'),
          income(DateTime(2026, 11, 1), 4500),
          expense(DateTime(2026, 11, 8), 400),
          expense(DateTime(2027, 1, 20), 99999),
        ],
        asOf: DateTime(2026, 12, 10),
        categoryId: 'c-food',
      );

      expect(result.categoryId, 'c-food');
      expect(result.projected, 500);
    });

    test('crosses the year boundary', () {
      final result = SpendingForecast.forNextMonth(
        transactions: [
          expense(DateTime(2026, 10, 1), 100),
          expense(DateTime(2026, 11, 1), 200),
          expense(DateTime(2026, 12, 1), 300),
        ],
        asOf: DateTime(2027, 1, 10),
      );

      expect(result.month, DateTime(2027, 2));
      expect(result.history.map((m) => m.month), [
        DateTime(2026, 10),
        DateTime(2026, 11),
        DateTime(2026, 12),
      ]);
      expect(result.projected, 200);
    });

    test('rounds the average once, to the nearest piaster', () {
      final result = SpendingForecast.forNextMonth(
        transactions: [
          expense(DateTime(2026, 10, 1), 100),
          expense(DateTime(2026, 11, 1), 100.01),
        ],
        asOf: DateTime(2026, 12, 10),
      );

      expect(result.projectedInPiasters, 10001);
    });

    test('no transactions gives no projection', () {
      final result = SpendingForecast.forNextMonth(
        transactions: const [],
        asOf: DateTime(2026, 12, 10),
      );

      expect(result.history, isEmpty);
      expect(result.hasProjection, isFalse);
    });
  });
}
