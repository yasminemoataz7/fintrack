import 'package:fintrack/features/reports/data/forecast_models.dart';
import 'package:fintrack/features/reports/logic/anomaly_detector.dart';
import 'package:fintrack/features/reports/logic/spending_forecast.dart';
import 'package:fintrack/features/transactions/data/demo_data.dart';
import 'package:flutter_test/flutter_test.dart';

/// Checks that the team demo data (tool/seed_data.dart) shows every
/// Reports feature in the demo: the forecast, next month's forecast and
/// the unusual spending days. The expected values are in
/// docs/member5-reports.md.
void main() {
  final today = DateTime(2026, 12, 15);
  final data = demoTransactions(today);
  final thisMonth = DateTime(2026, 12);

  test('this month has enough history for a forecast', () {
    final forecast = SpendingForecast.forMonth(
      month: thisMonth,
      transactions: data,
      asOf: today,
    );

    expect(forecast.status, ForecastStatus.inProgress);
    expect(forecast.spentInPiasters, 303000);
    expect(forecast.projectedInPiasters, 649286);
    expect(forecast.projectedInPiasters, greaterThan(forecast.spentInPiasters));
  });

  test('next month is forecast from the full months before', () {
    final next = SpendingForecast.forNextMonth(transactions: data, asOf: today);

    expect(next.history.map((m) => m.month), [
      DateTime(2026, 10),
      DateTime(2026, 11),
    ]);
    expect(next.projectedInPiasters, 664750);
  });

  test('the planned expensive days are flagged as unusual', () {
    List<DateTime> unusual(DateTime month) => AnomalyDetector.forMonth(
          month: month,
          transactions: data,
          asOf: today,
        ).anomalies.map((a) => a.date).toList();

    // "New shoes" (50 days ago) and "Dentist" (17 days ago).
    expect(unusual(DateTime(2026, 10)), contains(DateTime(2026, 10, 26)));
    expect(unusual(DateTime(2026, 11)), contains(DateTime(2026, 11, 28)));
  });

  test('the first month does not have 30 days of history yet', () {
    final september = AnomalyDetector.forMonth(
      month: DateTime(2026, 9),
      transactions: data,
      asOf: today,
    );

    expect(september.hasEnoughData, isFalse);
  });
}
