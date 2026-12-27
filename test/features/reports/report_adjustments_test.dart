import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/reports/logic/report_providers.dart';
import 'package:fintrack/features/transactions/data/mock_transaction_repository.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:fintrack/features/transactions/logic/transaction_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Keep the test month separate from the repository's sample transactions.
  final month = DateTime(2027, 1);
  late MockTransactionRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = MockTransactionRepository(now: DateTime(2026, 12, 6));
    container = ProviderContainer(
      overrides: [transactionRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    container.read(selectedReportMonthProvider.notifier).state = month;
  });

  Future<void> add(
    EntryType type,
    double amount, {
    bool adjustment = false,
  }) async {
    await repository.add(
      AppTransaction(
        id: '',
        walletId: 'test-wallet',
        type: type,
        amount: amount,
        occurredAt: month,
        isAdjustment: adjustment,
      ),
    );
  }

  test('a 500 opening balance leaves the report empty', () async {
    await add(EntryType.income, 500, adjustment: true);
    await container.read(reportTransactionsProvider.future);
    final report = container.read(monthlyReportProvider).requireValue;
    expect(report.totalIncome, 0);
    expect(report.isEmpty, isTrue);
  });

  test(
    'both correction directions are excluded without hiding real entries',
    () async {
      await add(EntryType.income, 100, adjustment: true);
      await add(EntryType.expense, 200, adjustment: true);
      await add(EntryType.income, 700);
      await add(EntryType.expense, 50);
      final rows = await container.read(reportTransactionsProvider.future);
      expect(rows.where((t) => t.isAdjustment), isEmpty);
      final report = container.read(monthlyReportProvider).requireValue;
      expect(report.totalIncome, 700);
      expect(report.totalExpenses, 50);
      expect(report.transactionCount, 2);
      final grouped = container
          .read(reportTransactionsByMonthProvider)
          .requireValue;
      expect(grouped[month]!.map((t) => t.amount), unorderedEquals([700, 50]));
    },
  );
}
