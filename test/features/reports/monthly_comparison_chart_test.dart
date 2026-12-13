import 'package:fintrack/features/reports/ui/charts/chart_colors.dart';
import 'package:fintrack/features/reports/ui/charts/monthly_comparison_chart.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'report_test_app.dart';

final comparisonChartFinder = find.byType(
  MonthlyComparisonChart,
);

final barChartFinder = find.descendant(
  of: comparisonChartFinder,
  matching: find.byType(BarChart),
);

Finder comparisonText(String text) {
  return find.descendant(
    of: comparisonChartFinder,
    matching: find.text(text),
  );
}

/// Loads the dashboard and scrolls to the comparison chart.
Future<void> pumpComparisonChart(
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
    comparisonChartFinder,
    200,
    scrollable: find.byType(Scrollable).first,
  );

  await tester.pumpAndSettle();
}

/// Returns the actual data supplied to fl_chart.
BarChartData getBarChartData(WidgetTester tester) {
  return tester.widget<BarChart>(barChartFinder).data;
}

void main() {
  group('MonthlyComparisonChart', () {
    testWidgets(
      'renders the monthly comparison bar chart',
      (tester) async {
        await pumpComparisonChart(tester);

        expect(
          comparisonChartFinder,
          findsOneWidget,
        );

        expect(
          comparisonText('Monthly comparison'),
          findsOneWidget,
        );

        expect(
          comparisonText('Last 6 months'),
          findsOneWidget,
        );

        expect(barChartFinder, findsOneWidget);

        expect(
          comparisonText('Total income'),
          findsOneWidget,
        );

        expect(
          comparisonText('Total expenses'),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'creates six groups with two bars per month',
      (tester) async {
        await pumpComparisonChart(tester);

        final data = getBarChartData(tester);

        final groups = data.barGroups;

        expect(groups, hasLength(6));

        for (int i = 0; i < groups.length; i++) {
          expect(groups[i].x, i);

          expect(
            groups[i].barRods,
            hasLength(2),
          );
        }
      },
    );

    testWidgets(
      'displays accurate monthly income and expenses',
      (tester) async {
        await pumpComparisonChart(tester);

        final groups = getBarChartData(tester).barGroups;

        // First four months contain no transactions.
        for (final group in groups.take(4)) {
          expect(group.barRods[0].toY, 0.0);
          expect(group.barRods[1].toY, 0.0);
        }

        // Previous month.
        expect(groups[4].barRods[0].toY, 3000.0);
        expect(groups[4].barRods[1].toY, 2085.0);

        // Current month.
        expect(groups[5].barRods[0].toY, 500.0);
        expect(groups[5].barRods[1].toY, 745.0);
      },
    );

    testWidgets(
      'uses correct bar colours and vertical axis scaling',
      (tester) async {
        await pumpComparisonChart(tester);

        final data = getBarChartData(tester);

        for (final group in data.barGroups) {
          expect(
            group.barRods[0].color,
            ReportChartColors.income,
          );

          expect(
            group.barRods[1].color,
            ReportChartColors.expense,
          );
        }

        expect(data.minY, 0.0);

        expect(
          data.maxY,
          greaterThanOrEqualTo(3000.0),
        );

        expect(
          data.gridData.horizontalInterval,
          greaterThan(0),
        );
      },
    );

    testWidgets(
      'updates when the selected month changes',
      (tester) async {
        await pumpComparisonChart(tester);

        final initialGroups = getBarChartData(tester).barGroups;

        expect(
          initialGroups.last.barRods[0].toY,
          500.0,
        );

        final previousButton = find.byKey(
          const Key('reports-previous-month'),
        );

        await tester.tap(previousButton);
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          comparisonChartFinder,
          200,
          scrollable: find.byType(Scrollable).first,
        );

        await tester.pumpAndSettle();

        final updatedGroups = getBarChartData(tester).barGroups;

        expect(updatedGroups, hasLength(6));

        expect(
          updatedGroups.last.barRods[0].toY,
          3000.0,
        );

        expect(
          updatedGroups.last.barRods[1].toY,
          2085.0,
        );

        final firstMonth = DateTime(
          previousMonth.year,
          previousMonth.month - 5,
        );

        expect(
          comparisonText(
            DateFormat.MMM('en').format(firstMonth),
          ),
          findsOneWidget,
        );

        expect(
          comparisonText(
            DateFormat.MMM('en').format(previousMonth),
          ),
          findsOneWidget,
        );

        expect(
          comparisonText(
            DateFormat.MMM('en').format(currentMonth),
          ),
          findsNothing,
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'displays empty state when all six months have no data',
      (tester) async {
        final repository = ReportTestRepository(
          transactions: [],
        );

        await pumpComparisonChart(
          tester,
          repository: repository,
        );

        expect(
          comparisonChartFinder,
          findsOneWidget,
        );

        expect(
          comparisonText('No data to display'),
          findsOneWidget,
        );

        expect(barChartFinder, findsNothing);

        expect(tester.takeException(), isNull);
      },
    );
  });
}
