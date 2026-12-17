import 'package:flutter_riverpod/flutter_riverpod.dart';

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

/// Calculates financial reports for the comparison period
/// using the shared transaction data.
final monthlyComparisonProvider =
    Provider.autoDispose<AsyncValue<List<MonthlyReport>>>((ref) {
  final months = ref.watch(comparisonMonthsProvider);

  final analytics = ref.watch(analyticsServiceProvider);

  final transactions = ref.watch(
    reportTransactionsByMonthProvider,
  );

  return transactions.whenData((grouped) {
    final reports = [
      for (final month in months)
        analytics.buildMonthlyReport(
          month: month,
          transactions: grouped[month] ?? const [],
        ),
    ];

    return List<MonthlyReport>.unmodifiable(reports);
  });
});
