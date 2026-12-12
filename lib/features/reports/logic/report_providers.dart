import 'package:flutter_riverpod/flutter_riverpod.dart';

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

/// Calculates the report for the selected month.
///
/// Automatically recalculates when transactions or
/// the selected month change.
final monthlyReportProvider = Provider<AsyncValue<MonthlyReport>>((ref) {
  final month = ref.watch(selectedReportMonthProvider);

  final transactions = ref.watch(
    monthTransactionsProvider(month),
  );

  final analytics = ref.watch(analyticsServiceProvider);

  return transactions.whenData(
    (items) => analytics.buildMonthlyReport(
      month: month,
      transactions: items,
    ),
  );
});
