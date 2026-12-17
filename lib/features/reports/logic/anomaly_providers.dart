import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/anomaly_models.dart';
import 'anomaly_detector.dart';
import 'forecast_providers.dart';
import 'report_providers.dart';

/// Unusual spending days in the selected Reports month.
///
/// Reuses the shared Reports transaction stream (the baseline needs the
/// 30 days before each day, which may be in the previous month).
final monthlyAnomaliesProvider =
    Provider.autoDispose<AsyncValue<AnomalyReport>>((ref) {
  final selected = ref.watch(selectedReportMonthProvider);
  final now = ref.watch(forecastClockProvider)();
  final transactions = ref.watch(reportTransactionsProvider);

  return transactions.whenData(
    (items) => AnomalyDetector.forMonth(
      month: DateTime(selected.year, selected.month),
      transactions: items,
      asOf: now,
    ),
  );
});
