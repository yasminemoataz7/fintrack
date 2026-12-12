import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/reports/logic/report_providers.dart';
import 'package:fintrack/features/transactions/data/mock_transaction_repository.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:fintrack/features/transactions/logic/transaction_providers.dart';
import 'dart:async';
import 'package:fintrack/features/reports/data/report_models.dart';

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
      await container.read(
        monthTransactionsProvider(december).future,
      );

      final report = container.read(monthlyReportProvider).requireValue;

      expect(report.totalIncome, 0);
      expect(report.totalExpenses, 215);
      expect(report.netIncome, -215);
      expect(report.transactionCount, 2);
    });

    test('updates report when selected month changes', () async {
      await container.read(
        monthTransactionsProvider(december).future,
      );

      container.read(selectedReportMonthProvider.notifier).state = november;

      await container.read(
        monthTransactionsProvider(november).future,
      );

      final report = container.read(monthlyReportProvider).requireValue;

      expect(report.month, november);
      expect(report.totalIncome, 3000);
      expect(report.totalExpenses, 2615);
      expect(report.netIncome, 385);
    });

    test('updates report when a transaction is added', () async {
      await container.read(
        monthTransactionsProvider(december).future,
      );

      final updatedReport = Completer<MonthlyReport>();

      final subscription = container.listen(
        monthlyReportProvider,
        (previous, next) {
          final report = next.asData?.value;

          if (report != null &&
              report.transactionCount == 3 &&
              !updatedReport.isCompleted) {
            updatedReport.complete(report);
          }
        },
      );

      addTearDown(subscription.close);

      // Allow the transaction stream to finish subscribing.
      await Future<void>.delayed(Duration.zero);

// Verify the initial report before adding a transaction.
      expect(
        container.read(monthlyReportProvider).requireValue.totalExpenses,
        215,
      );

      await repository.add(
        AppTransaction(
          id: 'test-new-expense',
          walletId: 'w-cash',
          categoryId: 'c-food',
          type: EntryType.expense,
          amount: 50,
          occurredAt: DateTime(2026, 12, 6),
        ),
      );

      final report = await updatedReport.future.timeout(
        const Duration(seconds: 5),
      );

      expect(report.totalExpenses, 265);
      expect(report.transactionCount, 3);
    });
  });
}
