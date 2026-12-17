import 'package:flutter_test/flutter_test.dart';

import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/reports/data/anomaly_models.dart';
import 'package:fintrack/features/reports/logic/anomaly_detector.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';

void main() {
  var nextId = 0;

  AppTransaction expense(
    DateTime date,
    double amount, {
    String? categoryId = 'c-food',
  }) =>
      AppTransaction(
        id: 'e-${nextId++}',
        walletId: 'test-wallet',
        type: EntryType.expense,
        amount: amount,
        occurredAt: date,
        categoryId: categoryId,
      );

  AppTransaction income(DateTime date, double amount) => AppTransaction(
        id: 'i-${nextId++}',
        walletId: 'test-wallet',
        type: EntryType.income,
        amount: amount,
        occurredAt: date,
        categoryId: 'c-allowance',
      );

  /// One expense at 10:00 every day from [from] to [to]; [amountFor] gives
  /// the amount by day index (0 = [from]).
  List<AppTransaction> daily(
    DateTime from,
    DateTime to,
    double Function(int index) amountFor,
  ) {
    final out = <AppTransaction>[];
    var i = 0;
    for (var d = from;
        !d.isAfter(to);
        d = DateTime(d.year, d.month, d.day + 1)) {
      out.add(expense(DateTime(d.year, d.month, d.day, 10), amountFor(i++)));
    }
    return out;
  }

  /// November: 50, 150, 50, 150, ... → mean 100, sample SD ≈ 50.85,
  /// limit ≈ 201.71 EGP.
  List<AppTransaction> alternatingNovember() => daily(
        DateTime(2026, 11, 1),
        DateTime(2026, 11, 30),
        (i) => i.isEven ? 50 : 150,
      );

  group('AnomalyDetector.forMonth', () {
    test('flags a day above mean + 2 standard deviations', () {
      final report = AnomalyDetector.forMonth(
        month: DateTime(2026, 12),
        transactions: [
          ...alternatingNovember(),
          expense(DateTime(2026, 12, 1, 12), 450),
        ],
        asOf: DateTime(2026, 12, 1, 23),
      );

      expect(report.month, DateTime(2026, 12));
      expect(report.evaluatedDays, 1);
      expect(report.hasEnoughData, isTrue);
      expect(report.anomalies, hasLength(1));

      final anomaly = report.anomalies.single;
      expect(anomaly.date, DateTime(2026, 12, 1));
      expect(anomaly.amountInPiasters, 45000);
      expect(anomaly.meanInPiasters, 10000);
      expect(anomaly.standardDeviationInPiasters, 5085);
      expect(anomaly.thresholdInPiasters, 20171);
      expect(anomaly.timesUsual, 4.5);
    });

    test('a day just above the limit is flagged, just below is not', () {
      AnomalyReport check(double amount) => AnomalyDetector.forMonth(
            month: DateTime(2026, 12),
            transactions: [
              ...alternatingNovember(),
              expense(DateTime(2026, 12, 1, 12), amount),
            ],
            asOf: DateTime(2026, 12, 1, 23),
          );

      expect(check(201.71).anomalies, hasLength(1));
      expect(check(201.70).anomalies, isEmpty);
    });

    test('needs 30 days of recorded history before checking a day', () {
      final report = AnomalyDetector.forMonth(
        month: DateTime(2026, 12),
        transactions: [
          ...daily(DateTime(2026, 11, 15), DateTime(2026, 12, 13), (_) => 100),
          expense(DateTime(2026, 12, 10, 12), 5000),
        ],
        asOf: DateTime(2026, 12, 13, 20),
      );

      expect(report.evaluatedDays, 0);
      expect(report.hasEnoughData, isFalse);
      expect(report.anomalies, isEmpty);
    });

    test('checks only days up to asOf once history is long enough', () {
      final report = AnomalyDetector.forMonth(
        month: DateTime(2026, 12),
        transactions: [
          ...daily(DateTime(2026, 11, 5), DateTime(2026, 12, 10), (_) => 100),
          expense(DateTime(2026, 12, 20, 12), 5000),
        ],
        asOf: DateTime(2026, 12, 10, 20),
      );

      // Dec 5 is the first day with 30 recorded days before it.
      expect(report.evaluatedDays, 6);
      expect(report.anomalies, isEmpty);
    });

    test('with identical days, only a higher day is unusual', () {
      final steady = daily(
        DateTime(2026, 11, 1),
        DateTime(2026, 11, 30),
        (_) => 100,
      );

      final same = AnomalyDetector.forMonth(
        month: DateTime(2026, 12),
        transactions: [...steady, expense(DateTime(2026, 12, 1, 12), 100)],
        asOf: DateTime(2026, 12, 1, 23),
      );
      final higher = AnomalyDetector.forMonth(
        month: DateTime(2026, 12),
        transactions: [...steady, expense(DateTime(2026, 12, 1, 12), 100.01)],
        asOf: DateTime(2026, 12, 1, 23),
      );

      expect(same.anomalies, isEmpty);
      expect(higher.anomalies.single.standardDeviationInPiasters, 0);
      expect(higher.anomalies.single.thresholdInPiasters, 10000);
    });

    test('recorded days with no spending count as zero', () {
      final report = AnomalyDetector.forMonth(
        month: DateTime(2026, 12),
        transactions: [
          income(DateTime(2026, 11, 1), 4500),
          expense(DateTime(2026, 12, 1, 12), 40),
        ],
        asOf: DateTime(2026, 12, 1, 23),
      );

      final anomaly = report.anomalies.single;
      expect(anomaly.meanInPiasters, 0);
      expect(anomaly.timesUsual, isNull);
    });

    test('ignores income, days without spending and anything after asOf', () {
      final report = AnomalyDetector.forMonth(
        month: DateTime(2026, 12),
        transactions: [
          ...alternatingNovember(),
          income(DateTime(2026, 12, 1, 9), 9000),
          expense(DateTime(2026, 12, 2, 18), 9000),
        ],
        asOf: DateTime(2026, 12, 2, 12),
      );

      expect(report.evaluatedDays, 2);
      expect(report.anomalies, isEmpty);
    });

    test("breaks the day's spending down by category", () {
      final report = AnomalyDetector.forMonth(
        month: DateTime(2026, 12),
        transactions: [
          ...alternatingNovember(),
          expense(DateTime(2026, 12, 1, 9), 150, categoryId: 'c-transport'),
          expense(DateTime(2026, 12, 1, 13), 200),
          expense(DateTime(2026, 12, 1, 20), 100),
          expense(DateTime(2026, 12, 1, 21), 25, categoryId: null),
        ],
        asOf: DateTime(2026, 12, 1, 23),
      );

      final categories = report.anomalies.single.categories;
      expect(categories.map((c) => c.categoryId), [
        'c-food',
        'c-transport',
        null,
      ]);
      expect(categories.first.amountInPiasters, 30000);
      expect(categories.first.transactionCount, 2);
      expect(report.anomalies.single.amount, 475);
    });

    test('an earlier unusual day stays in the baseline of later days', () {
      final report = AnomalyDetector.forMonth(
        month: DateTime(2026, 12),
        transactions: daily(
          DateTime(2026, 10, 1),
          DateTime(2026, 12, 31),
          (i) {
            final day = DateTime(2026, 10, 1 + i);
            final spike = day.month == 12 && (day.day == 5 || day.day == 20);
            return spike ? 1000 : 100;
          },
        ),
        asOf: DateTime(2026, 12, 31, 23),
      );

      expect(report.evaluatedDays, 31);
      expect(report.anomalies.map((a) => a.date), [
        DateTime(2026, 12, 5),
        DateTime(2026, 12, 20),
      ]);
      // Dec 20's baseline holds Dec 5: mean 130, SD ≈ 164.3, limit ≈ 458.6.
      expect(report.anomalies.last.meanInPiasters, 13000);
      expect(report.anomalies.last.thresholdInPiasters, 45863);
    });

    test('uses December as the baseline for early January', () {
      final report = AnomalyDetector.forMonth(
        month: DateTime(2027, 1),
        transactions: [
          ...daily(DateTime(2026, 12, 1), DateTime(2027, 1, 2), (_) => 80),
          expense(DateTime(2027, 1, 3, 12), 300),
        ],
        asOf: DateTime(2027, 1, 3, 23),
      );

      expect(report.evaluatedDays, 3);
      expect(report.anomalies.single.date, DateTime(2027, 1, 3));
      expect(report.anomalies.single.meanInPiasters, 8000);
    });

    test('no transactions means not enough data', () {
      final report = AnomalyDetector.forMonth(
        month: DateTime(2026, 12),
        transactions: const [],
        asOf: DateTime(2026, 12, 15),
      );

      expect(report.hasEnoughData, isFalse);
      expect(report.isEmpty, isTrue);
    });
  });
}
