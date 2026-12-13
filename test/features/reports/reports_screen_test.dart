import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/reports/ui/charts/category_donut_chart.dart';
import 'package:fintrack/features/reports/ui/charts/daily_spending_chart.dart';
import 'package:fintrack/features/reports/ui/charts/monthly_comparison_chart.dart';
import 'package:fintrack/features/reports/ui/widgets/category_spending_list.dart';
import 'package:fintrack/features/reports/ui/widgets/financial_summary.dart';
import 'package:fintrack/features/reports/ui/widgets/report_statistics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'report_test_app.dart';

final previousButton = find.byKey(
  const Key('reports-previous-month'),
);

final nextButton = find.byKey(
  const Key('reports-next-month'),
);

/// Finds text inside a specific widget instead of searching
/// the entire dashboard.
Finder textInside<T extends Widget>(String text) {
  return find.descendant(
    of: find.byType(T),
    matching: find.text(text),
  );
}

/// Finds a particular financial summary value.
Finder summaryText(String text) {
  return textInside<FinancialSummary>(text);
}

/// Scrolls until the required dashboard section is available.
Future<void> scrollToSection(
  WidgetTester tester,
  Finder section,
) async {
  await tester.scrollUntilVisible(
    section,
    300,
    scrollable: find.byType(Scrollable).first,
  );

  await tester.pumpAndSettle();
}

void main() {
  group('Financial summary', () {
    testWidgets('shows correct financial totals', (tester) async {
      await pumpReportsScreen(tester);

      expect(find.text('Reports'), findsOneWidget);

      expect(summaryText('EGP 500.00'), findsOneWidget);
      expect(summaryText('EGP 745.00'), findsOneWidget);
      expect(summaryText('-EGP 245.00'), findsOneWidget);
      expect(summaryText('-49%'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('shows category spending breakdown', (tester) async {
      await pumpReportsScreen(tester);

      await scrollToSection(
        tester,
        find.byType(CategorySpendingList),
      );

      expect(
        textInside<CategorySpendingList>('Spending breakdown'),
        findsOneWidget,
      );

      for (final name in [
        'Groceries',
        'Mobile & Internet',
        'Education',
        'Food & Drinks',
        'Transport',
      ]) {
        expect(
          textInside<CategorySpendingList>(name),
          findsOneWidget,
        );
      }

      expect(
        find.descendant(
          of: find.byType(CategorySpendingList),
          matching: find.byType(LinearProgressIndicator),
        ),
        findsNWidgets(5),
      );
    });

    testWidgets('shows monthly statistics', (tester) async {
      await pumpReportsScreen(tester);

      await scrollToSection(
        tester,
        find.byType(ReportStatistics),
      );

      expect(
        textInside<ReportStatistics>('Monthly statistics'),
        findsOneWidget,
      );

      expect(
        textInside<ReportStatistics>('Transactions'),
        findsOneWidget,
      );

      expect(
        textInside<ReportStatistics>('6'),
        findsOneWidget,
      );

      expect(
        textInside<ReportStatistics>('Average expense'),
        findsOneWidget,
      );

      expect(
        textInside<ReportStatistics>('EGP 149.00'),
        findsOneWidget,
      );

      expect(
        textInside<ReportStatistics>('Highest spending category'),
        findsOneWidget,
      );

      expect(
        textInside<ReportStatistics>('Groceries'),
        findsOneWidget,
      );
    });
  });

  group('Month navigation', () {
    testWidgets('navigates to previous month', (tester) async {
      await pumpReportsScreen(tester);

      await tester.tap(previousButton);
      await tester.pumpAndSettle();

      expect(
        find.text(DateFormat.yMMMM('en').format(previousMonth)),
        findsOneWidget,
      );

      expect(summaryText('EGP 3,000.00'), findsOneWidget);
      expect(summaryText('EGP 2,085.00'), findsOneWidget);
      expect(summaryText('EGP 915.00'), findsOneWidget);
    });

    testWidgets('returns to current month', (tester) async {
      await pumpReportsScreen(tester);

      await tester.tap(previousButton);
      await tester.pumpAndSettle();

      await tester.tap(nextButton);
      await tester.pumpAndSettle();

      expect(
        find.text(DateFormat.yMMMM('en').format(currentMonth)),
        findsOneWidget,
      );

      expect(summaryText('EGP 745.00'), findsOneWidget);
      expect(summaryText('-EGP 245.00'), findsOneWidget);
    });

    testWidgets(
      'prevents navigation into future months',
      (tester) async {
        await pumpReportsScreen(tester);

        final button = tester.widget<IconButton>(nextButton);

        expect(button.onPressed, isNull);
      },
    );
  });

  group('Application states', () {
    testWidgets('shows empty report message', (tester) async {
      await pumpReportsScreen(
        tester,
        month: emptyMonth,
      );

      expect(
        find.text('No transactions this month'),
        findsOneWidget,
      );

      expect(find.byType(FinancialSummary), findsNothing);

      expect(find.byType(CategoryDonutChart), findsNothing);
      expect(find.byType(DailySpendingChart), findsNothing);

      expect(
        find.byType(MonthlyComparisonChart),
        findsOneWidget,
      );

      expect(previousButton, findsOneWidget);
      expect(nextButton, findsOneWidget);
    });

    testWidgets('shows loading indicator', (tester) async {
      final repository = SlowReportRepository();

      await pumpReportsScreen(
        tester,
        repository: repository,
        settle: false,
      );

      await tester.pump();

      expect(
        find.byType(CircularProgressIndicator),
        findsOneWidget,
      );

      expect(find.byType(FinancialSummary), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await repository.close();
    });

    testWidgets(
      'shows error message when loading fails',
      (tester) async {
        final repository = FlakyReportRepository();

        await pumpReportsScreen(
          tester,
          repository: repository,
        );

        expect(
          find.text("Couldn't load reports"),
          findsOneWidget,
        );

        expect(find.text('Try again'), findsOneWidget);
        expect(find.byType(FinancialSummary), findsNothing);
      },
    );

    testWidgets(
      'retry recovers from loading failure',
      (tester) async {
        final repository = FlakyReportRepository();

        await pumpReportsScreen(
          tester,
          repository: repository,
        );

        expect(
          repository.watchesForMonth(currentMonth),
          1,
        );

        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();

        expect(
          repository.watchesForMonth(currentMonth),
          2,
        );

        expect(
          find.text("Couldn't load reports"),
          findsNothing,
        );

        expect(
          find.byType(FinancialSummary),
          findsOneWidget,
        );

        expect(summaryText('EGP 745.00'), findsOneWidget);
      },
    );
  });

  group('Custom categories and edge cases', () {
    testWidgets(
      'displays a custom spending category',
      (tester) async {
        final repository = ReportTestRepository(
          transactions: [
            ...reportTestTransactions,
            testTransaction(
              id: 'gaming-expense',
              type: EntryType.expense,
              amount: 100,
              date: currentMonth,
              categoryId: 'c-gaming',
            ),
          ],
        );

        await pumpReportsScreen(
          tester,
          repository: repository,
          categories: {
            ...reportTestCategories,
            'c-gaming': const Category(
              id: 'c-gaming',
              name: 'Gaming',
              type: EntryType.expense,
              icon: 'sports_esports',
            ),
          },
        );

        expect(summaryText('EGP 845.00'), findsOneWidget);
        expect(summaryText('-EGP 345.00'), findsOneWidget);
        expect(summaryText('-69%'), findsOneWidget);

        expect(
          textInside<CategoryDonutChart>('Gaming'),
          findsOneWidget,
        );

        await scrollToSection(
          tester,
          find.byType(CategorySpendingList),
        );

        expect(
          textInside<CategorySpendingList>('Gaming'),
          findsOneWidget,
        );

        expect(
          textInside<CategorySpendingList>('EGP 100.00'),
          findsOneWidget,
        );

        expect(
          find.descendant(
            of: find.byType(CategorySpendingList),
            matching: find.byType(LinearProgressIndicator),
          ),
          findsNWidgets(6),
        );

        await scrollToSection(
          tester,
          find.byType(ReportStatistics),
        );

        expect(
          textInside<ReportStatistics>('7'),
          findsOneWidget,
        );

        expect(
          textInside<ReportStatistics>('EGP 140.83'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'handles month without income',
      (tester) async {
        final repository = ReportTestRepository(
          transactions: [
            testTransaction(
              id: 'expense-only',
              type: EntryType.expense,
              amount: 200,
              date: currentMonth,
              categoryId: 'c-food',
            ),
          ],
        );

        await pumpReportsScreen(
          tester,
          repository: repository,
        );

        expect(summaryText('EGP 0.00'), findsOneWidget);
        expect(summaryText('-EGP 200.00'), findsOneWidget);
        expect(summaryText('N/A'), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'handles month without expenses',
      (tester) async {
        final repository = ReportTestRepository(
          transactions: [
            testTransaction(
              id: 'income-only',
              type: EntryType.income,
              amount: 500,
              date: currentMonth,
            ),
          ],
        );

        await pumpReportsScreen(
          tester,
          repository: repository,
        );

        expect(summaryText('EGP 0.00'), findsOneWidget);
        expect(summaryText('100%'), findsOneWidget);

        expect(
          textInside<CategoryDonutChart>(
            'No expenses this month',
          ),
          findsOneWidget,
        );

        expect(
          textInside<DailySpendingChart>(
            'No expenses this month',
          ),
          findsOneWidget,
        );

        await scrollToSection(
          tester,
          find.byType(CategorySpendingList),
        );

        expect(
          textInside<CategorySpendingList>(
            'No expenses this month',
          ),
          findsOneWidget,
        );

        expect(
          find.descendant(
            of: find.byType(CategorySpendingList),
            matching: find.byType(LinearProgressIndicator),
          ),
          findsNothing,
        );

        await scrollToSection(
          tester,
          find.byType(ReportStatistics),
        );

        expect(
          textInside<ReportStatistics>('N/A'),
          findsNWidgets(2),
        );
      },
    );

    testWidgets(
      'handles unknown and uncategorized expenses',
      (tester) async {
        final repository = ReportTestRepository(
          transactions: [
            testTransaction(
              id: 'unknown-expense',
              type: EntryType.expense,
              amount: 100,
              date: currentMonth,
              categoryId: 'missing-category',
            ),
            testTransaction(
              id: 'uncategorized-expense',
              type: EntryType.expense,
              amount: 50,
              date: currentMonth,
            ),
          ],
        );

        await pumpReportsScreen(
          tester,
          repository: repository,
        );

        expect(summaryText('-EGP 150.00'), findsOneWidget);

        await scrollToSection(
          tester,
          find.byType(CategorySpendingList),
        );

        expect(
          textInside<CategorySpendingList>(
            'Unknown category',
          ),
          findsOneWidget,
        );

        expect(
          textInside<CategorySpendingList>(
            'Uncategorized',
          ),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Localization and appearance', () {
    testWidgets(
      'renders Arabic and right-to-left layout',
      (tester) async {
        await pumpReportsScreen(
          tester,
          locale: const Locale('ar'),
        );

        expect(find.text('التقارير'), findsOneWidget);

        expect(
          summaryText('صافي الدخل'),
          findsOneWidget,
        );

        expect(
          summaryText('إجمالي الدخل'),
          findsOneWidget,
        );

        expect(
          summaryText('إجمالي المصروفات'),
          findsOneWidget,
        );

        expect(
          find.text('الرسوم البيانية المالية'),
          findsOneWidget,
        );

        final context = tester.element(
          find.byType(FinancialSummary),
        );

        expect(
          Directionality.of(context),
          TextDirection.rtl,
        );

        expect(
          tester.getCenter(previousButton).dx,
          greaterThan(tester.getCenter(nextButton).dx),
        );

        await tester.tap(previousButton);
        await tester.pumpAndSettle();

        expect(
          find.text(
            DateFormat.yMMMM('ar').format(previousMonth),
          ),
          findsOneWidget,
        );

        await scrollToSection(
          tester,
          find.byType(CategorySpendingList),
        );

        expect(
          textInside<CategorySpendingList>(
            'توزيع المصروفات',
          ),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'renders correctly in dark mode',
      (tester) async {
        await pumpReportsScreen(
          tester,
          themeMode: ThemeMode.dark,
        );

        final context = tester.element(
          find.byType(FinancialSummary),
        );

        expect(
          Theme.of(context).brightness,
          Brightness.dark,
        );

        expect(summaryText('EGP 745.00'), findsOneWidget);
        expect(summaryText('-EGP 245.00'), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );
  });
}
