import 'package:flutter_test/flutter_test.dart';

import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:fintrack/features/reports/logic/analytics_service.dart';

void main() {
  const service = AnalyticsService();
  final month = DateTime(2026, 12);

  // Helper function for creating test transactions.
  AppTransaction transaction({
    required String id,
    required double amount,
    required EntryType type,
    required DateTime date,
    String? categoryId,
  }) {
    return AppTransaction(
      id: id,
      walletId: 'test-wallet',
      amount: amount,
      type: type,
      occurredAt: date,
      categoryId: categoryId,
    );
  }

  group('AnalyticsService', () {
    test('calculates monthly financial totals correctly', () {
      final report = service.buildMonthlyReport(
        month: month,
        transactions: [
          transaction(
            id: '1',
            amount: 3000,
            type: EntryType.income,
            date: DateTime(2026, 12, 1),
          ),
          transaction(
            id: '2',
            amount: 200,
            type: EntryType.expense,
            date: DateTime(2026, 12, 2),
            categoryId: 'c-food',
          ),
          transaction(
            id: '3',
            amount: 100,
            type: EntryType.expense,
            date: DateTime(2026, 12, 3),
            categoryId: 'c-transport',
          ),
        ],
      );

      expect(report.totalIncome, 3000);
      expect(report.totalExpenses, 300);
      expect(report.netIncome, 2700);
      expect(report.savingsRate, 90);
      expect(report.transactionCount, 3);
      expect(report.incomeCount, 1);
      expect(report.expenseCount, 2);
      expect(report.averageExpense, 150);
    });

    test('groups expenses by category correctly', () {
      final report = service.buildMonthlyReport(
        month: month,
        transactions: [
          transaction(
            id: '1',
            amount: 100,
            type: EntryType.expense,
            date: DateTime(2026, 12, 1),
            categoryId: 'c-food',
          ),
          transaction(
            id: '2',
            amount: 150,
            type: EntryType.expense,
            date: DateTime(2026, 12, 2),
            categoryId: 'c-food',
          ),
          transaction(
            id: '3',
            amount: 50,
            type: EntryType.expense,
            date: DateTime(2026, 12, 3),
            categoryId: 'c-transport',
          ),
        ],
      );

      expect(report.categorySpending.length, 2);
      expect(report.topCategory?.categoryId, 'c-food');
      expect(report.topCategory?.amount, 250);
      expect(report.topCategory?.transactionCount, 2);
      expect(
        report.topCategory?.percentageOf(
          report.totalExpensesInPiasters,
        ),
        closeTo(83.33, 0.01),
      );
    });

    test('groups expenses by day and includes zero-spending days', () {
      final report = service.buildMonthlyReport(
        month: month,
        transactions: [
          transaction(
            id: '1',
            amount: 100,
            type: EntryType.expense,
            date: DateTime(2026, 12, 1, 10),
          ),
          transaction(
            id: '2',
            amount: 50,
            type: EntryType.expense,
            date: DateTime(2026, 12, 1, 18),
          ),
        ],
      );

      expect(report.dailySpending.length, 31);
      expect(report.dailySpending[0].amount, 150);
      expect(report.dailySpending[1].amount, 0);
    });

    test('excludes transactions outside the selected month', () {
      final report = service.buildMonthlyReport(
        month: month,
        transactions: [
          transaction(
            id: '1',
            amount: 100,
            type: EntryType.expense,
            date: DateTime(2026, 11, 30),
          ),
          transaction(
            id: '2',
            amount: 200,
            type: EntryType.expense,
            date: DateTime(2026, 12, 1),
          ),
          transaction(
            id: '3',
            amount: 300,
            type: EntryType.expense,
            date: DateTime(2027, 1, 1),
          ),
        ],
      );

      expect(report.totalExpenses, 200);
      expect(report.transactionCount, 1);
    });

    test('includes uncategorized expenses', () {
      final report = service.buildMonthlyReport(
        month: month,
        transactions: [
          transaction(
            id: '1',
            amount: 75,
            type: EntryType.expense,
            date: DateTime(2026, 12, 5),
          ),
        ],
      );

      expect(report.totalExpenses, 75);
      expect(report.categorySpending.length, 1);
      expect(report.categorySpending.first.categoryId, isNull);
      expect(report.categorySpending.first.amount, 75);
    });

    test('supports custom category IDs', () {
      final report = service.buildMonthlyReport(
        month: month,
        transactions: [
          transaction(
            id: '1',
            amount: 500,
            type: EntryType.expense,
            date: DateTime(2026, 12, 6),
            categoryId: 'custom-fitness',
          ),
        ],
      );

      expect(report.topCategory?.categoryId, 'custom-fitness');
      expect(report.topCategory?.amount, 500);
    });

    test('handles an empty month safely', () {
      final report = service.buildMonthlyReport(
        month: month,
        transactions: [],
      );

      expect(report.isEmpty, isTrue);
      expect(report.totalIncome, 0);
      expect(report.totalExpenses, 0);
      expect(report.netIncome, 0);
      expect(report.transactionCount, 0);
      expect(report.averageExpense, 0);
      expect(report.topCategory, isNull);
      expect(report.savingsRate, isNull);
      expect(report.categorySpending, isEmpty);
      expect(report.dailySpending.length, 31);
    });

    test('handles expenses without income', () {
      final report = service.buildMonthlyReport(
        month: month,
        transactions: [
          transaction(
            id: '1',
            amount: 200,
            type: EntryType.expense,
            date: DateTime(2026, 12, 1),
          ),
        ],
      );

      expect(report.totalIncome, 0);
      expect(report.netIncome, -200);
      expect(report.savingsRate, isNull);
    });

    test('preserves financial precision using integer piasters', () {
      final report = service.buildMonthlyReport(
        month: month,
        transactions: [
          transaction(
            id: '1',
            amount: 0.1,
            type: EntryType.expense,
            date: DateTime(2026, 12, 1),
          ),
          transaction(
            id: '2',
            amount: 0.2,
            type: EntryType.expense,
            date: DateTime(2026, 12, 2),
          ),
        ],
      );

      expect(report.totalExpensesInPiasters, 30);
      expect(report.totalExpenses, 0.3);
    });

    test('supports February in a leap year', () {
      final report = service.buildMonthlyReport(
        month: DateTime(2028, 2),
        transactions: [],
      );

      expect(report.dailySpending.length, 29);
    });

    test('handles spending greater than income', () {
      final report = service.buildMonthlyReport(
        month: month,
        transactions: [
          transaction(
            id: '1',
            amount: 1000,
            type: EntryType.income,
            date: DateTime(2026, 12, 1),
          ),
          transaction(
            id: '2',
            amount: 1500,
            type: EntryType.expense,
            date: DateTime(2026, 12, 2),
          ),
        ],
      );

      expect(report.netIncome, -500);
      expect(report.savingsRate, -50);
    });
  });
}
