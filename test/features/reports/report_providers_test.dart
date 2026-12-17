import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/reports/data/report_models.dart';
import 'package:fintrack/features/reports/logic/report_providers.dart';
import 'package:fintrack/features/transactions/data/mock_transaction_repository.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:fintrack/features/transactions/logic/transaction_providers.dart';

/// Waits until the final calculated report is available.
Future<MonthlyReport> waitForReport(
  ProviderContainer container, {
  required DateTime month,
  bool Function(MonthlyReport)? condition,
}) async {
  final completer = Completer<MonthlyReport>();

  final subscription = container.listen(
    monthlyReportProvider,
    (previous, next) {
      if (completer.isCompleted) return;

      next.when(
        data: (report) {
          if (report.month == month &&
              (condition == null || condition(report))) {
            completer.complete(report);
          }
        },
        loading: () {},
        error: (error, stackTrace) {
          completer.completeError(error, stackTrace);
        },
      );
    },
    fireImmediately: true,
  );

  try {
    return await completer.future.timeout(
      const Duration(seconds: 5),
    );
  } finally {
    subscription.close();
  }
}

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
        transactionRepositoryProvider.overrideWithValue(
          repository,
        ),
      ],
    );

    container.read(selectedReportMonthProvider.notifier).state = december;

    // Keep the report provider alive throughout each test.
    container.listen(
      monthlyReportProvider,
      (previous, next) {},
    );
  });

  tearDown(() {
    container.dispose();
  });

  group('Report providers', () {
    test('calculates a report from mock transactions', () async {
      final report = await waitForReport(
        container,
        month: december,
      );

      final allTransactions = await repository.list();

      final transactions = allTransactions.where((transaction) {
        final date = transaction.occurredAt.toLocal();

        return date.year == december.year && date.month == december.month;
      }).toList();

      final expectedIncome = transactions
          .where((t) => t.type == EntryType.income)
          .fold<double>(0, (sum, t) => sum + t.amount);

      final expectedExpenses = transactions
          .where((t) => t.type == EntryType.expense)
          .fold<double>(0, (sum, t) => sum + t.amount);

      expect(report.month, december);

      expect(
        report.totalIncome,
        closeTo(expectedIncome, 0.001),
      );

      expect(
        report.totalExpenses,
        closeTo(expectedExpenses, 0.001),
      );

      expect(
        report.netIncome,
        closeTo(expectedIncome - expectedExpenses, 0.001),
      );

      expect(report.transactionCount, transactions.length);
    });

    test('updates report when selected month changes', () async {
      await waitForReport(
        container,
        month: december,
      );

      container.read(selectedReportMonthProvider.notifier).state = november;

      final report = await waitForReport(
        container,
        month: november,
      );

      final allTransactions = await repository.list();

      final transactions = allTransactions.where((transaction) {
        final date = transaction.occurredAt.toLocal();

        return date.year == november.year && date.month == november.month;
      }).toList();

      final expectedIncome = transactions
          .where((t) => t.type == EntryType.income)
          .fold<double>(0, (sum, t) => sum + t.amount);

      final expectedExpenses = transactions
          .where((t) => t.type == EntryType.expense)
          .fold<double>(0, (sum, t) => sum + t.amount);

      expect(report.month, november);

      expect(
        report.totalIncome,
        closeTo(expectedIncome, 0.001),
      );

      expect(
        report.totalExpenses,
        closeTo(expectedExpenses, 0.001),
      );

      expect(
        report.netIncome,
        closeTo(expectedIncome - expectedExpenses, 0.001),
      );

      expect(report.transactionCount, transactions.length);
    });

    test('updates report when a transaction is added', () async {
      final initialReport = await waitForReport(
        container,
        month: december,
      );

      const newExpense = 50.0;

      final expectedCount = initialReport.transactionCount + 1;

      // Start listening before adding the transaction.
      final updatedReportFuture = waitForReport(
        container,
        month: december,
        condition: (report) => report.transactionCount == expectedCount,
      );

      // Allow the repository stream to finish subscribing.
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

      final report = await updatedReportFuture;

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
