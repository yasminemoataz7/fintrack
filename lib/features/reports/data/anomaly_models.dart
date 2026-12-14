import 'report_models.dart';

/// One day whose spending was unusually high compared with the days before.
class SpendingAnomaly {
  SpendingAnomaly({
    required this.date,
    required this.amountInPiasters,
    required this.meanInPiasters,
    required this.standardDeviationInPiasters,
    required this.thresholdInPiasters,
    required List<CategorySpending> categories,
  }) : categories = List.unmodifiable(categories);

  /// The local calendar day (midnight).
  final DateTime date;

  /// Total expenses on [date].
  final int amountInPiasters;

  /// Average daily spending over the baseline days (rounded).
  final int meanInPiasters;

  /// Standard deviation of daily spending over the baseline days (rounded).
  final int standardDeviationInPiasters;

  /// mean + 2 × standard deviation (rounded). [amountInPiasters] is above it.
  final int thresholdInPiasters;

  /// What the day's spending was made of, highest first.
  final List<CategorySpending> categories;

  double get amount => amountInPiasters / 100;
  double get mean => meanInPiasters / 100;
  double get standardDeviation => standardDeviationInPiasters / 100;
  double get threshold => thresholdInPiasters / 100;

  /// How many times the usual daily spending; null when the usual is zero.
  double? get timesUsual =>
      meanInPiasters <= 0 ? null : amountInPiasters / meanInPiasters;
}

/// Unusual spending days found in one month.
class AnomalyReport {
  AnomalyReport({
    required this.month,
    required this.evaluatedDays,
    required List<SpendingAnomaly> anomalies,
  }) : anomalies = List.unmodifiable(anomalies);

  /// First day of the month.
  final DateTime month;

  /// Days of [month] that had enough history to be checked.
  final int evaluatedDays;

  /// Unusual days, in date order.
  final List<SpendingAnomaly> anomalies;

  /// No day of the month could be checked yet.
  bool get hasEnoughData => evaluatedDays > 0;

  bool get isEmpty => anomalies.isEmpty;
}
