import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/reports/ui/widgets/financial_summary.dart';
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

void main() {
  group('Financial summary', () {
    testWidgets('shows correct financial totals', (tester) async {
      await pumpReportsScreen(tester);

      expect(find.text('Reports'), findsOneWidget);
      expect(find.text('EGP 500.00'), findsOneWidget);
      expect(find.text('EGP 745.00'), findsOneWidget);
      expect(find.text('-EGP 245.00'), findsOneWidget);
      expect(find.text('-49%'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('shows category spending breakdown', (tester) async {
      await pumpReportsScreen(tester);

      expect(find.text('Spending breakdown'), findsOneWidget);

      expect(find.text('Groceries'), findsWidgets);
      expect(find.text('Mobile & Internet'), findsOneWidget);
      expect(find.text('Education'), findsOneWidget);
      expect(find.text('Food & Drinks'), findsOneWidget);
      expect(find.text('Transport'), findsOneWidget);

      expect(
        find.byType(LinearProgressIndicator),
        findsNWidgets(5),
      );
    });

    testWidgets('shows monthly statistics', (tester) async {
      await pumpReportsScreen(tester);

      expect(find.text('Monthly statistics'), findsOneWidget);
      expect(find.text('Transactions'), findsOneWidget);
      expect(find.text('6'), findsOneWidget);
      expect(find.text('Average expense'), findsOneWidget);
      expect(find.text('EGP 149.00'), findsOneWidget);

      expect(
        find.text('Highest spending category'),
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

      expect(find.text('EGP 3,000.00'), findsOneWidget);
      expect(find.text('EGP 2,085.00'), findsWidgets);
      expect(find.text('EGP 915.00'), findsOneWidget);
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

      expect(find.text('EGP 745.00'), findsOneWidget);
      expect(find.text('-EGP 245.00'), findsOneWidget);
    });

    testWidgets('prevents navigation into future months', (tester) async {
      await pumpReportsScreen(tester);

      final button = tester.widget<IconButton>(nextButton);

      expect(button.onPressed, isNull);
    });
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

    testWidgets('shows error message when loading fails', (tester) async {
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
    });

    testWidgets('retry recovers from loading failure', (tester) async {
      final repository = FlakyReportRepository();

      await pumpReportsScreen(
        tester,
        repository: repository,
      );

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(repository.watches, 2);

      expect(
        find.text("Couldn't load reports"),
        findsNothing,
      );

      expect(find.byType(FinancialSummary), findsOneWidget);
      expect(find.text('EGP 745.00'), findsOneWidget);
    });
  });

  group('Custom categories and edge cases', () {
    testWidgets('displays a custom spending category', (tester) async {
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

      expect(find.text('Gaming'), findsOneWidget);
      expect(find.text('EGP 100.00'), findsOneWidget);
      expect(find.text('EGP 845.00'), findsOneWidget);
      expect(find.text('-EGP 345.00'), findsOneWidget);
      expect(find.text('-69%'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
      expect(find.text('EGP 140.83'), findsOneWidget);

      expect(
        find.byType(LinearProgressIndicator),
        findsNWidgets(6),
      );
    });

    testWidgets('handles month without income', (tester) async {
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

      expect(find.text('EGP 0.00'), findsOneWidget);
      expect(find.text('-EGP 200.00'), findsOneWidget);
      expect(find.text('N/A'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('handles month without expenses', (tester) async {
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

      expect(find.text('EGP 0.00'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('No expenses this month'), findsOneWidget);
      expect(find.text('N/A'), findsNWidgets(2));

      expect(
        find.byType(LinearProgressIndicator),
        findsNothing,
      );
    });

    testWidgets('handles unknown and uncategorized expenses', (tester) async {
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

      expect(find.text('Unknown category'), findsWidgets);
      expect(find.text('Uncategorized'), findsOneWidget);
      expect(find.text('-EGP 150.00'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });

  group('Localization and appearance', () {
    testWidgets('renders Arabic and right-to-left layout', (tester) async {
      await pumpReportsScreen(
        tester,
        locale: const Locale('ar'),
      );

      expect(find.text('التقارير'), findsOneWidget);
      expect(find.text('صافي الدخل'), findsOneWidget);
      expect(find.text('إجمالي الدخل'), findsOneWidget);
      expect(find.text('إجمالي المصروفات'), findsOneWidget);
      expect(find.text('توزيع المصروفات'), findsOneWidget);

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
        find.text(DateFormat.yMMMM('ar').format(previousMonth)),
        findsOneWidget,
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('renders correctly in dark mode', (tester) async {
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

      expect(find.text('EGP 745.00'), findsOneWidget);
      expect(find.text('-EGP 245.00'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
