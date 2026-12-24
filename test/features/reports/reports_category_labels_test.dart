import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/reports/ui/widgets/category_spending_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'report_test_app.dart';

/// Default categories are stored in English and shown in the app language
/// (M4's categoryLabel). The user's own categories stay as typed.
void main() {
  const categories = <String, Category>{
    'c-groceries': Category(
      id: 'c-groceries',
      name: 'Groceries',
      type: EntryType.expense,
      icon: 'local_grocery_store',
      isDefault: true,
    ),
    'c-own': Category(
      id: 'c-own',
      name: 'Gym',
      type: EntryType.expense,
      icon: 'fitness_center',
    ),
  };

  final repository = ReportTestRepository(
    transactions: [
      testTransaction(
        id: 'e1',
        type: EntryType.expense,
        amount: 300,
        date: currentMonth,
        categoryId: 'c-groceries',
      ),
      testTransaction(
        id: 'e2',
        type: EntryType.expense,
        amount: 100,
        date: currentMonth,
        categoryId: 'c-own',
      ),
    ],
  );

  Finder inBreakdown(String text) => find.descendant(
        of: find.byType(CategorySpendingList),
        matching: find.text(text),
      );

  Future<void> showBreakdown(WidgetTester tester, Locale locale) async {
    await pumpReportsScreen(
      tester,
      locale: locale,
      repository: repository,
      categories: categories,
    );

    await tester.scrollUntilVisible(
      find.byType(CategorySpendingList),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Arabic shows default categories in Arabic', (tester) async {
    await showBreakdown(tester, const Locale('ar'));

    expect(inBreakdown('بقالة'), findsOneWidget);
    expect(inBreakdown('Groceries'), findsNothing);
    expect(inBreakdown('Gym'), findsOneWidget);
  });

  testWidgets('English is unchanged', (tester) async {
    await showBreakdown(tester, const Locale('en'));

    expect(inBreakdown('Groceries'), findsOneWidget);
    expect(inBreakdown('Gym'), findsOneWidget);
  });
}
