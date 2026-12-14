import 'dart:async';

import 'package:fintrack/core/providers.dart';
import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/reports/data/anomaly_models.dart';
import 'package:fintrack/features/reports/logic/anomaly_providers.dart';
import 'package:fintrack/features/reports/logic/forecast_providers.dart';
import 'package:fintrack/features/reports/logic/report_providers.dart';
import 'package:fintrack/features/reports/ui/charts/daily_spending_chart.dart';
import 'package:fintrack/features/reports/ui/widgets/unusual_spending_card.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:fintrack/features/transactions/logic/transaction_providers.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'report_test_app.dart';

/// The pinned "now" for every test in this file.
final asOf = DateTime(2026, 12, 15, 12);
final december = DateTime(2026, 12);

/// One expense at 10:00 on every day from [from] to [to].
List<AppTransaction> dailyExpenses(
  DateTime from,
  DateTime to,
  double Function(int index) amountFor,
) {
  final out = <AppTransaction>[];
  var i = 0;
  for (var d = from; !d.isAfter(to); d = DateTime(d.year, d.month, d.day + 1)) {
    out.add(
      testTransaction(
        id: 'a-${d.month}-${d.day}',
        type: EntryType.expense,
        amount: amountFor(i++),
        date: DateTime(d.year, d.month, d.day, 10),
        categoryId: 'c-groceries',
      ),
    );
  }
  return out;
}

/// November alternates 50 / 150 EGP (usual 100 a day, limit ≈ 201.71);
/// December 1 has 450 EGP of food and transport.
final withUnusualDay = [
  ...dailyExpenses(
    DateTime(2026, 11, 1),
    DateTime(2026, 11, 30),
    (i) => i.isEven ? 50 : 150,
  ),
  testTransaction(
    id: 'big-food',
    type: EntryType.expense,
    amount: 300,
    date: DateTime(2026, 12, 1, 13),
    categoryId: 'c-food',
  ),
  testTransaction(
    id: 'big-transport',
    type: EntryType.expense,
    amount: 150,
    date: DateTime(2026, 12, 1, 18),
    categoryId: 'c-transport',
  ),
];

final cardFinder = find.byType(UnusualSpendingCard);

Finder inCard(Finder finder) =>
    find.descendant(of: cardFinder, matching: finder);

Future<void> pumpAnomalies(
  WidgetTester tester, {
  required List<AppTransaction> transactions,
  DateTime? month,
  Locale locale = const Locale('en'),
  ThemeMode themeMode = ThemeMode.light,
}) async {
  await pumpReportsScreen(
    tester,
    month: month ?? december,
    repository: ReportTestRepository(transactions: transactions),
    locale: locale,
    themeMode: themeMode,
    overrides: [forecastClockProvider.overrideWithValue(() => asOf)],
  );
}

Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  group('UnusualSpendingCard', () {
    testWidgets('explains an unusual day and what it was spent on',
        (tester) async {
      await pumpAnomalies(tester, transactions: withUnusualDay);
      await scrollTo(tester, cardFinder);

      expect(find.byKey(const Key('anomaly-1')), findsOneWidget);
      expect(inCard(find.text('Tue, Dec 1')), findsOneWidget);
      expect(inCard(find.text('EGP 450.00')), findsOneWidget);
      expect(
        inCard(find.text('About 4.5× your usual EGP 100.00 a day')),
        findsOneWidget,
      );
      expect(
        inCard(find.text('Your usual range goes up to EGP 201.71 a day')),
        findsOneWidget,
      );
      expect(
        inCard(find.text('Food & Drinks EGP 300.00 · Transport EGP 150.00')),
        findsOneWidget,
      );
    });

    testWidgets('says when no day stands out', (tester) async {
      await pumpAnomalies(
        tester,
        transactions: dailyExpenses(DateTime(2026, 11, 1), asOf, (_) => 100),
      );
      await scrollTo(tester, cardFinder);

      expect(find.byKey(const Key('anomaly-none')), findsOneWidget);
      expect(
        inCard(find.text('No unusual spending days this month.')),
        findsOneWidget,
      );
    });

    testWidgets('says when there is not enough history', (tester) async {
      await pumpAnomalies(
        tester,
        transactions: dailyExpenses(DateTime(2026, 12, 1), asOf, (_) => 100),
      );
      await scrollTo(tester, cardFinder);

      expect(find.byKey(const Key('anomaly-not-enough-data')), findsOneWidget);
    });

    testWidgets('is hidden for a month with no expenses', (tester) async {
      await pumpAnomalies(
        tester,
        transactions: withUnusualDay,
        month: DateTime(2026, 10),
      );

      expect(cardFinder, findsNothing);
    });

    testWidgets('marks the unusual day on the daily chart', (tester) async {
      await pumpAnomalies(tester, transactions: withUnusualDay);

      final chart = find.byType(DailySpendingChart);
      await scrollTo(tester, chart);

      expect(
        find.byKey(const Key('daily-chart-anomaly-legend')),
        findsOneWidget,
      );

      final data = tester
          .widget<LineChart>(
            find.descendant(of: chart, matching: find.byType(LineChart)),
          )
          .data;
      final bar = data.lineBarsData.first;
      FlDotCirclePainter painterFor(FlSpot spot) =>
          bar.dotData.getDotPainter(spot, 0, bar, 0) as FlDotCirclePainter;

      expect(painterFor(const FlSpot(1, 450)).radius, 5);
      expect(painterFor(const FlSpot(2, 100)).radius, 3);
    });

    testWidgets('renders in Arabic and dark mode', (tester) async {
      await pumpAnomalies(
        tester,
        transactions: withUnusualDay,
        locale: const Locale('ar'),
        themeMode: ThemeMode.dark,
      );
      await scrollTo(tester, cardFinder);

      expect(inCard(find.text('أيام إنفاق غير معتاد')), findsOneWidget);
      expect(
        Directionality.of(tester.element(cardFinder)),
        TextDirection.rtl,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('monthlyAnomaliesProvider', () {
    test('follows the selected month and shares the Reports stream', () async {
      final repository = _CountingRepository(withUnusualDay);
      final container = ProviderContainer(
        overrides: [
          useMocksProvider.overrideWithValue(true),
          selectedReportMonthProvider.overrideWith((ref) => december),
          forecastClockProvider.overrideWithValue(() => asOf),
          transactionRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      Future<AnomalyReport> next(DateTime month) {
        final done = Completer<AnomalyReport>();
        final sub = container.listen(
          monthlyAnomaliesProvider,
          (previous, value) {
            final report = value.valueOrNull;
            if (report != null && report.month == month && !done.isCompleted) {
              done.complete(report);
            }
          },
          fireImmediately: true,
        );
        return done.future
            .timeout(const Duration(seconds: 10))
            .whenComplete(sub.close);
      }

      final keepAlive = [
        container.listen(monthlyReportProvider, (previous, value) {}),
        container.listen(monthlyAnomaliesProvider, (previous, value) {}),
      ];

      try {
        final dec = await next(december);
        expect(dec.anomalies.single.date, DateTime(2026, 12, 1));

        container.read(selectedReportMonthProvider.notifier).state =
            DateTime(2026, 11);
        final nov = await next(DateTime(2026, 11));
        expect(nov.hasEnoughData, isFalse);

        expect(repository.allWatches, 1);
        expect(repository.monthWatches, 0);
      } finally {
        for (final s in keepAlive) {
          s.close();
        }
      }
    });
  });
}

class _CountingRepository extends ReportTestRepository {
  _CountingRepository(List<AppTransaction> transactions)
      : super(transactions: transactions);

  int allWatches = 0;
  int monthWatches = 0;

  @override
  Stream<List<AppTransaction>> watchAll() {
    allWatches++;
    return super.watchAll();
  }

  @override
  Stream<List<AppTransaction>> watchByMonth(DateTime month) {
    monthWatches++;
    return super.watchByMonth(month);
  }
}
