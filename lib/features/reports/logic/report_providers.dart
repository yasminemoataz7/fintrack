import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../transactions/data/transaction_models.dart';
import '../../transactions/logic/transaction_providers.dart';
import '../data/report_models.dart';
import 'analytics_service.dart';

/// Provides the analytics calculation service.
final analyticsServiceProvider = Provider<AnalyticsService>(
  (ref) => const AnalyticsService(),
);

/// Stores the currently selected report month.
final selectedReportMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();

  return DateTime(now.year, now.month);
});

/// A single shared transaction stream for the Reports module.
///
/// Automatically releases its subscription when no longer used.
final reportTransactionsProvider =
    StreamProvider.autoDispose<List<AppTransaction>>((ref) {
  final repository = ref.watch(transactionRepositoryProvider);

  // Opening balances and corrections move wallet balances, not cash flow.
  return repository.watchAll().map(
        (items) => items.where((t) => !t.isAdjustment).toList(growable: false),
      );
});

/// Groups transactions by their local calendar month.
///
/// Recalculates only when the transaction data changes.
final reportTransactionsByMonthProvider =
    Provider.autoDispose<AsyncValue<Map<DateTime, List<AppTransaction>>>>(
        (ref) {
  final transactions = ref.watch(reportTransactionsProvider);

  return transactions.whenData((items) {
    final grouped = <DateTime, List<AppTransaction>>{};

    for (final transaction in items) {
      final date = transaction.occurredAt.toLocal();

      final month = DateTime(date.year, date.month);

      grouped
          .putIfAbsent(
            month,
            () => <AppTransaction>[],
          )
          .add(transaction);
    }

    return Map<DateTime, List<AppTransaction>>.unmodifiable({
      for (final entry in grouped.entries)
        entry.key: List<AppTransaction>.unmodifiable(entry.value),
    });
  });
});

/// Calculates the report for the selected month.
final monthlyReportProvider =
    Provider.autoDispose<AsyncValue<MonthlyReport>>((ref) {
  final selectedMonth = ref.watch(selectedReportMonthProvider);

  final month = DateTime(
    selectedMonth.year,
    selectedMonth.month,
  );

  final transactions = ref.watch(
    reportTransactionsByMonthProvider,
  );

  final analytics = ref.watch(analyticsServiceProvider);

  return transactions.whenData(
    (grouped) => analytics.buildMonthlyReport(
      month: month,
      transactions: grouped[month] ?? const <AppTransaction>[],
    ),
  );
});
