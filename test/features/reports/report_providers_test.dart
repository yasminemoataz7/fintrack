import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/reports/data/report_models.dart';
import 'package:fintrack/features/reports/logic/report_providers.dart';
import 'package:fintrack/features/transactions/data/mock_transaction_repository.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:fintrack/features/transactions/logic/transaction_providers.dart';

void main() {
  late MockTransactionRepository repository;
  late ProviderContainer container;

  final december = DateTime(2026, 12);
  final november = DateTime(2026, 11);

  setUp(() {
    repository = MockTransactionRepository(
      now: DateTime(2026, 12, 6),
    );

    container = ProviderContainer(
      overrides: [
        transactionRepositoryProvider.overrideWithValue(repository),
      ],
    );

    container.read(selectedReportMonthProvider.notifier).state = december;
  });

  tearDown(() {
    container.dispose();
  });

  group('Report providers', () {
    test('calculates a report from mock transactions', () async {
      final transactions = await container.read(
        monthTransactionsProvider(december).future,
      );

      final expectedIncome = transactions
          .where((t) => t.type == EntryType.income)
          .fold<double>(0, (sum, t) => sum + t.amount);

      final expectedExpenses = transactions
          .where((t) => t.type == EntryType.expense)
          .fold<double>(0, (sum, t) => sum + t.amount);

      final report = container.read(monthlyReportProvider).requireValue;

      expect(report.month, december);
      expect(report.totalIncome, closeTo(expectedIncome, 0.001));
      expect(report.totalExpenses, closeTo(expectedExpenses, 0.001));
      expect(
        report.netIncome,
        closeTo(expectedIncome - expectedExpenses, 0.001),
      );
      expect(report.transactionCount, transactions.length);
    });

    test('updates report when selected month changes', () async {
      await container.read(
        monthTransactionsProvider(december).future,
      );

      container.read(selectedReportMonthProvider.notifier).state = november;

      final transactions = await container.read(
        monthTransactionsProvider(november).future,
      );

      final expectedIncome = transactions
          .where((t) => t.type == EntryType.income)
          .fold<double>(0, (sum, t) => sum + t.amount);

      final expectedExpenses = transactions
          .where((t) => t.type == EntryType.expense)
          .fold<double>(0, (sum, t) => sum + t.amount);

      final report = container.read(monthlyReportProvider).requireValue;

      expect(report.month, november);
      expect(report.totalIncome, closeTo(expectedIncome, 0.001));
      expect(report.totalExpenses, closeTo(expectedExpenses, 0.001));
      expect(
        report.netIncome,
        closeTo(expectedIncome - expectedExpenses, 0.001),
      );
      expect(report.transactionCount, transactions.length);
    });

    test('updates report when a transaction is added', () async {
      await container.read(
        monthTransactionsProvider(december).future,
      );

      final initialReport = container.read(monthlyReportProvider).requireValue;

      final updatedReport = Completer<MonthlyReport>();

      const newExpense = 50.0;

      final expectedCount = initialReport.transactionCount + 1;

      final subscription = container.listen(
        monthlyReportProvider,
        (previous, next) {
          final report = next.asData?.value;

          if (report != null &&
              report.transactionCount == expectedCount &&
              !updatedReport.isCompleted) {
            updatedReport.complete(report);
          }
        },
      );

      addTearDown(subscription.close);

      // Allow the transaction stream to finish subscribing.
      await Future<void>.delayed(Duration.zero);

      await repository.add(
        AppTransaction(
          id: 'test-new-expense',
          walletId: 'w-cash',
          categoryId: 'c-food',
          type: EntryType.expense,
          amount: newExpense,
          occurredAt: DateTime(2026, 12, 6),
        ),
      );

      final report = await updatedReport.future.timeout(
        const Duration(seconds: 5),
      );

      expect(
        report.totalExpenses,
        closeTo(initialReport.totalExpenses + newExpense, 0.001),
      );

      expect(report.transactionCount, expectedCount);

      expect(report.totalIncome, initialReport.totalIncome);

      expect(
        report.netIncome,
        closeTo(initialReport.netIncome - newExpense, 0.001),
      );
    });
  });
}
