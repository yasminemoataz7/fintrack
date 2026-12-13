import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/reports/ui/charts/category_donut_chart.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'report_test_app.dart';

final donutChartFinder = find.byType(CategoryDonutChart);

final centerAmountFinder = find.byKey(
  const Key('donut-center-amount'),
);

final groceriesLegendFinder = find.byKey(
  const Key('donut-category-c-groceries'),
);

Finder donutText(String text) {
  return find.descendant(
    of: donutChartFinder,
    matching: find.text(text),
  );
}

/// Scrolls to the donut chart and waits for its animations.
Future<void> pumpDonutChart(
  WidgetTester tester, {
  ReportTestRepository? repository,
}) async {
  await pumpReportsScreen(
    tester,
    repository: repository,
  );

  await tester.scrollUntilVisible(
    donutChartFinder,
    200,
    scrollable: find.byType(Scrollable).first,
  );

  await tester.pumpAndSettle();
}

void main() {
  group('CategoryDonutChart', () {
    testWidgets(
      'renders the category donut chart',
      (tester) async {
        await pumpDonutChart(tester);

        expect(donutChartFinder, findsOneWidget);

        expect(
          donutText('Spending by category'),
          findsOneWidget,
        );

        expect(
          find.descendant(
            of: donutChartFinder,
            matching: find.byType(PieChart),
          ),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'displays correct total expenses in the center',
      (tester) async {
        await pumpDonutChart(tester);

        final centerAmount = tester.widget<Text>(
          centerAmountFinder,
        );

        expect(centerAmount.data, 'EGP 745.00');

        expect(
          donutText('Total expenses'),
          findsOneWidget,
        );

        expect(
          donutText('100%'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'creates chart sections with correct expense amounts',
      (tester) async {
        await pumpDonutChart(tester);

        final chart = tester.widget<PieChart>(
          find.descendant(
            of: donutChartFinder,
            matching: find.byType(PieChart),
          ),
        );

        final sections = chart.data.sections;

        expect(sections, hasLength(5));

        expect(
          sections.map((section) => section.value).toList(),
          [320.0, 150.0, 120.0, 95.0, 60.0],
        );

        final total = sections.fold<double>(
          0,
          (sum, section) => sum + section.value,
        );

        expect(total, 745.0);
      },
    );

    testWidgets(
      'updates the center when a category is selected',
      (tester) async {
        await pumpDonutChart(tester);

        await tester.ensureVisible(groceriesLegendFinder);

        await tester.tap(groceriesLegendFinder);

        await tester.pumpAndSettle();

        final centerAmount = tester.widget<Text>(
          centerAmountFinder,
        );

        expect(centerAmount.data, 'EGP 320.00');

        expect(
          donutText('Groceries'),
          findsNWidgets(2),
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'resets the selection when the same category is tapped again',
      (tester) async {
        await pumpDonutChart(tester);

        await tester.ensureVisible(groceriesLegendFinder);

        await tester.tap(groceriesLegendFinder);
        await tester.pumpAndSettle();

        expect(
          tester.widget<Text>(centerAmountFinder).data,
          'EGP 320.00',
        );

        await tester.tap(groceriesLegendFinder);
        await tester.pumpAndSettle();

        expect(
          tester.widget<Text>(centerAmountFinder).data,
          'EGP 745.00',
        );

        expect(
          donutText('Total expenses'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'displays empty state when there are no expenses',
      (tester) async {
        final repository = ReportTestRepository(
          transactions: [
            testTransaction(
              id: 'donut-income-only',
              type: EntryType.income,
              amount: 500,
              date: currentMonth,
            ),
          ],
        );

        await pumpDonutChart(
          tester,
          repository: repository,
        );

        expect(
          donutText('No expenses this month'),
          findsOneWidget,
        );

        expect(
          find.descendant(
            of: donutChartFinder,
            matching: find.byType(PieChart),
          ),
          findsNothing,
        );

        expect(centerAmountFinder, findsNothing);

        expect(tester.takeException(), isNull);
      },
    );
  });
}
