import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/reports/ui/charts/daily_spending_chart.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'report_test_app.dart';

final dailyChartFinder = find.byType(DailySpendingChart);

final lineChartFinder = find.descendant(
  of: dailyChartFinder,
  matching: find.byType(LineChart),
);

Finder dailyChartText(String text) {
  return find.descendant(
    of: dailyChartFinder,
    matching: find.text(text),
  );
}

/// Loads the reports screen and scrolls to the daily chart.
Future<void> pumpDailyChart(
  WidgetTester tester, {
  ReportTestRepository? repository,
  DateTime? month,
}) async {
  await pumpReportsScreen(
    tester,
    repository: repository,
    month: month,
  );

  await tester.scrollUntilVisible(
    dailyChartFinder,
    200,
    scrollable: find.byType(Scrollable).first,
  );

  await tester.pumpAndSettle();
}

/// Returns the actual data supplied to fl_chart.
LineChartData getLineChartData(WidgetTester tester) {
  return tester.widget<LineChart>(lineChartFinder).data;
}

/// Creates controlled historical transactions.
ReportTestRepository createDailyTestRepository() {
  final month = previousMonth;

  DateTime day(int value) {
    return DateTime(month.year, month.month, value);
  }

  return ReportTestRepository(
    transactions: [
      testTransaction(
        id: 'daily-expense-1',
        type: EntryType.expense,
        amount: 100,
        date: day(1),
        categoryId: 'c-food',
      ),
      testTransaction(
        id: 'daily-expense-2',
        type: EntryType.expense,
        amount: 200,
        date: day(3),
        categoryId: 'c-groceries',
      ),
      testTransaction(
        id: 'daily-expense-3',
        type: EntryType.expense,
        amount: 50,
        date: day(3),
        categoryId: 'c-food',
      ),
      testTransaction(
        id: 'daily-income-1',
        type: EntryType.income,
        amount: 500,
        date: day(5),
      ),
      testTransaction(
        id: 'daily-expense-4',
        type: EntryType.expense,
        amount: 150,
        date: day(6),
        categoryId: 'c-education',
      ),
    ],
  );
}

void main() {
  group('DailySpendingChart', () {
    testWidgets(
      'renders the daily spending line chart',
      (tester) async {
        await pumpDailyChart(
          tester,
          repository: createDailyTestRepository(),
          month: previousMonth,
        );

        expect(dailyChartFinder, findsOneWidget);

        expect(
          dailyChartText('Daily spending'),
          findsOneWidget,
        );

        expect(lineChartFinder, findsOneWidget);

        expect(
          dailyChartText('Day'),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'contains accurate daily expense amounts',
      (tester) async {
        await pumpDailyChart(
          tester,
          repository: createDailyTestRepository(),
          month: previousMonth,
        );

        final data = getLineChartData(tester);

        expect(data.lineBarsData, hasLength(1));

        final spots = data.lineBarsData.single.spots;

        expect(spots[0].x, 1.0);
        expect(spots[0].y, 100.0);

        expect(spots[2].x, 3.0);
        expect(spots[2].y, 250.0);

        expect(spots[5].x, 6.0);
        expect(spots[5].y, 150.0);

        final total = spots.fold<double>(
          0,
          (sum, spot) => sum + spot.y,
        );

        expect(total, 500.0);

        expect(data.minY, 0.0);
        expect(data.maxY, greaterThanOrEqualTo(250.0));
      },
    );

    testWidgets(
      'includes zero-spending days and excludes income',
      (tester) async {
        await pumpDailyChart(
          tester,
          repository: createDailyTestRepository(),
          month: previousMonth,
        );

        final spots = getLineChartData(tester).lineBarsData.single.spots;

        // Day 2: no transactions.
        expect(spots[1].x, 2.0);
        expect(spots[1].y, 0.0);

        // Day 4: no transactions.
        expect(spots[3].x, 4.0);
        expect(spots[3].y, 0.0);

        // Day 5: income only.
        expect(spots[4].x, 5.0);
        expect(spots[4].y, 0.0);

        // Day 7: no transactions.
        expect(spots[6].x, 7.0);
        expect(spots[6].y, 0.0);
      },
    );

    testWidgets(
      'current month excludes future days',
      (tester) async {
        final today = DateTime.now();

        await pumpDailyChart(tester);

        final data = getLineChartData(tester);

        // The first line is actual spending; a second, dashed line (the
        // forecast's expected daily spending) may follow it.
        final spots = data.lineBarsData.first.spots;

        expect(spots, hasLength(today.day));

        expect(spots.first.x, 1.0);

        expect(
          spots.last.x,
          today.day.toDouble(),
        );

        expect(
          spots.every((spot) => spot.x <= today.day),
          isTrue,
        );
      },
    );

    testWidgets(
      'current month draws the expected daily spending as a dashed line',
      (tester) async {
        final today = DateTime.now();
        final daysInMonth = DateTime(today.year, today.month + 1, 0).day;

        await pumpDailyChart(tester);

        final data = getLineChartData(tester);

        if (today.day == daysInMonth) {
          // Nothing left to forecast on the last day of the month.
          expect(data.lineBarsData, hasLength(1));
          return;
        }

        expect(data.lineBarsData, hasLength(2));

        final expected = data.lineBarsData[1];

        expect(expected.dashArray, isNotNull);
        expect(expected.spots.first.x, today.day.toDouble());
        expect(expected.spots.last.x, daysInMonth.toDouble());
        expect(
          expected.spots.map((spot) => spot.y).toSet(),
          hasLength(1),
        );
        expect(data.maxX, daysInMonth.toDouble());
        expect(
          find.byKey(const Key('daily-chart-expected-legend')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'historical month displays every day of the month',
      (tester) async {
        await pumpDailyChart(
          tester,
          repository: createDailyTestRepository(),
          month: previousMonth,
        );

        final daysInMonth = DateTime(
          previousMonth.year,
          previousMonth.month + 1,
          0,
        ).day;

        final data = getLineChartData(tester);

        final spots = data.lineBarsData.single.spots;

        expect(spots, hasLength(daysInMonth));

        expect(spots.first.x, 1.0);

        expect(
          spots.last.x,
          daysInMonth.toDouble(),
        );

        expect(
          data.maxX,
          daysInMonth.toDouble(),
        );
      },
    );

    testWidgets(
      'displays empty state when there are no expenses',
      (tester) async {
        final repository = ReportTestRepository(
          transactions: [
            testTransaction(
              id: 'daily-income-only',
              type: EntryType.income,
              amount: 500,
              date: currentMonth,
            ),
          ],
        );

        await pumpDailyChart(
          tester,
          repository: repository,
        );

        expect(dailyChartFinder, findsOneWidget);

        expect(
          dailyChartText('No expenses this month'),
          findsOneWidget,
        );

        expect(lineChartFinder, findsNothing);

        expect(tester.takeException(), isNull);
      },
    );
  });
}
