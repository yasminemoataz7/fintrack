import 'dart:math' as math;

import '../../categories/data/category_models.dart';
import '../../transactions/data/transaction_models.dart';
import '../data/anomaly_models.dart';
import '../data/report_models.dart';

/// Finds days with unusually high spending (M5, project plan: "a day more
/// than two standard deviations above the mean").
///
/// For each day of the month up to [asOf]:
///   baseline  = daily expense totals of the [baselineDays] days before it
///               (the day itself is left out, so a huge day can't raise its
///               own limit; days with no spending count as 0)
///   threshold = mean + 2 × standard deviation of the baseline
///   unusual   = the day's total > threshold
///
/// A day is checked only when the user's records cover its whole baseline,
/// i.e. the first recorded transaction is at least [baselineDays] days
/// earlier. The sample standard deviation (n − 1) is used. Today may be
/// flagged as soon as its spending so far passes the limit.
///
/// Pure Dart: no Flutter, no storage; the clock is passed in as [asOf].
class AnomalyDetector {
  const AnomalyDetector._();

  /// Days before the checked day that form its baseline.
  static const int baselineDays = 30;

  /// Standard deviations above the mean for a day to count as unusual.
  static const double deviations = 2;

  static AnomalyReport forMonth({
    required DateTime month,
    required Iterable<AppTransaction> transactions,
    required DateTime asOf,
  }) {
    final monthStart = DateTime(month.year, month.month);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final today = DateTime(asOf.year, asOf.month, asOf.day);

    DateTime? firstDay;
    final dailyTotals = <DateTime, int>{};
    final dailyCategories = <DateTime, Map<String?, List<int>>>{};

    for (final transaction in transactions) {
      final date = transaction.occurredAt.toLocal();
      if (date.isAfter(asOf)) continue;

      final day = DateTime(date.year, date.month, date.day);
      if (firstDay == null || day.isBefore(firstDay)) firstDay = day;

      if (transaction.type != EntryType.expense) continue;
      final piasters = (transaction.amount * 100).round();
      dailyTotals[day] = (dailyTotals[day] ?? 0) + piasters;

      // [total, count] per category for the day's breakdown.
      final perCategory = dailyCategories.putIfAbsent(day, () => {});
      final entry = perCategory.putIfAbsent(
        transaction.categoryId,
        () => [0, 0],
      );
      entry[0] += piasters;
      entry[1] += 1;
    }

    var evaluated = 0;
    final anomalies = <SpendingAnomaly>[];

    if (firstDay != null) {
      for (var d = 1; d <= daysInMonth; d++) {
        final day = DateTime(monthStart.year, monthStart.month, d);
        if (day.isAfter(today)) break;

        final baselineStart =
            DateTime(day.year, day.month, day.day - baselineDays);
        if (baselineStart.isBefore(firstDay)) continue;
        evaluated++;

        final amount = dailyTotals[day] ?? 0;
        if (amount <= 0) continue;

        final values = [
          for (var i = 1; i <= baselineDays; i++)
            dailyTotals[DateTime(day.year, day.month, day.day - i)] ?? 0,
        ];
        final mean = values.reduce((a, b) => a + b) / values.length;
        final variance = values.fold<double>(
              0,
              (sum, v) => sum + (v - mean) * (v - mean),
            ) /
            (values.length - 1);
        final sd = math.sqrt(variance);
        final threshold = mean + deviations * sd;

        if (amount <= threshold) continue;

        final categories = (dailyCategories[day] ?? const {})
            .entries
            .map(
              (e) => CategorySpending(
                categoryId: e.key,
                amountInPiasters: e.value[0],
                transactionCount: e.value[1],
              ),
            )
            .toList()
          ..sort((a, b) => b.amountInPiasters.compareTo(a.amountInPiasters));

        anomalies.add(
          SpendingAnomaly(
            date: day,
            amountInPiasters: amount,
            meanInPiasters: mean.round(),
            standardDeviationInPiasters: sd.round(),
            thresholdInPiasters: threshold.round(),
            categories: categories,
          ),
        );
      }
    }

    return AnomalyReport(
      month: monthStart,
      evaluatedDays: evaluated,
      anomalies: anomalies,
    );
  }
}
