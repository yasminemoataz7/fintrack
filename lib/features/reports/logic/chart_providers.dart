import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../transactions/logic/transaction_providers.dart';
import '../data/report_models.dart';
import 'report_providers.dart';

/// Number of months displayed in the comparison chart.
const comparisonMonthCount = 6;

/// Returns the selected month and the five previous months,
/// ordered from oldest to newest.
final comparisonMonthsProvider = Provider<List<DateTime>>((ref) {
  final selectedMonth = ref.watch(
    selectedReportMonthProvider,
  );

  return List.generate(
    comparisonMonthCount,
    (index) {
      final offset = comparisonMonthCount - 1 - index;

      return DateTime(
        selectedMonth.year,
        selectedMonth.month - offset,
      );
    },
    growable: false,
  );
});

/// Calculates financial reports for the comparison period.
///
/// Automatically updates when the selected month changes
/// or transactions within the comparison period change.
final monthlyComparisonProvider =
    Provider<AsyncValue<List<MonthlyReport>>>((ref) {
  final months = ref.watch(comparisonMonthsProvider);

  final analytics = ref.watch(analyticsServiceProvider);

  final transactionStates = [
    for (final month in months) ref.watch(monthTransactionsProvider(month)),
  ];

  // Return an error if any month's transactions failed to load.
  for (final state in transactionStates) {
    if (state.hasError) {
      return AsyncError<List<MonthlyReport>>(
        state.error!,
        state.stackTrace ?? StackTrace.current,
      );
    }
  }

  // Wait until every month's transactions are available.
  if (transactionStates.any((state) => state.isLoading)) {
    return const AsyncLoading<List<MonthlyReport>>();
  }

  // Reuse the existing analytics service for every month.
  final reports = [
    for (int i = 0; i < months.length; i++)
      analytics.buildMonthlyReport(
        month: months[i],
        transactions: transactionStates[i].requireValue,
      ),
  ];

  return AsyncData<List<MonthlyReport>>(
    List.unmodifiable(reports),
  );
});
