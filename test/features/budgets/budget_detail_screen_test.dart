import 'package:fintrack/features/budgets/data/budget_models.dart';
import 'package:fintrack/features/budgets/data/income_allocation_models.dart';
import 'package:fintrack/features/budgets/data/mock_budget_repository.dart';
import 'package:fintrack/features/budgets/data/mock_income_allocation_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'budget_test_app.dart';

Finder byKey(String key) => find.byKey(Key(key));

String textOf(WidgetTester tester, String key) => tester.widget<Text>(byKey(key)).data!;

Future<void> openDetail(WidgetTester tester, String budgetId, {MockBudgetRepository? budgets}) =>
    pumpScreen(tester, location: '/budgets/$budgetId', budgets: budgets);

void main() {
  group('normal state', () {
    testWidgets('warning (≥80%): alert, pace, projection and transactions', (tester) async {
      await openDetail(tester, 'b-groceries');

      expect(find.text('Groceries'), findsOneWidget); // app bar
      expect(find.text('December 2026'), findsOneWidget);
      expect(textOf(tester, 'budget-detail-spent'), 'EGP 320.00');
      expect(textOf(tester, 'budget-detail-limit'), 'of EGP 350.00');
      expect(find.text('91% used · EGP 30.00 left'), findsOneWidget);
      expect(find.text("You've used 91% of this budget."), findsOneWidget);
      // 30 left / 7 days (Dec 25–31)
      expect(find.text('EGP 4.29 a day for the next 7 days'), findsOneWidget);
      // M5 forecast for groceries: 320 so far + 320 / 14 days × 6 left ≈ 457 > 350
      expect(byKey('budget-detail-projection'), findsOneWidget);
      expect(find.text('Carrefour'), findsOneWidget);
      expect(find.text('−EGP 320.00'), findsOneWidget);
    });

    testWidgets('too little history for a forecast → no "go over" warning', (tester) async {
      await pumpScreen(tester,
          location: '/budgets/b-groceries', transactions: RecentOnlyTransactions());
      expect(find.text('EGP 4.29 a day for the next 7 days'), findsOneWidget); // pace still shown
      expect(byKey('budget-detail-projection'), findsNothing);
    });

    testWidgets('exceeded (≥100%): over-by alert, nothing left per day', (tester) async {
      await openDetail(tester, 'b-mobile');
      expect(find.text("You're over this budget by EGP 30.00."), findsOneWidget);
      expect(find.text('Nothing left to spend here this month.'), findsOneWidget);
      expect(byKey('budget-detail-projection'), findsNothing); // already over
    });

    testWidgets('ok (<80%): no alert; transactions newest first', (tester) async {
      await openDetail(tester, 'b-food');
      expect(byKey('budget-detail-alert'), findsNothing);
      expect(find.text('EGP 60.00 a day for the next 7 days'), findsOneWidget); // 420 / 7
      expect(byKey('budget-detail-projection'), findsNothing); // forecast ≈ 221 < 600
      expect(byKey('budget-txn-t-7'), findsOneWidget); // Talabat, Dec 24
      expect(byKey('budget-txn-t-2'), findsOneWidget); // Koshary, Dec 10
      expect(tester.getTopLeft(byKey('budget-txn-t-7')).dy,
          lessThan(tester.getTopLeft(byKey('budget-txn-t-2')).dy));
      expect(byKey('budget-txn-t-5'), findsNothing); // groceries isn't food
    });

    testWidgets('extra income put toward it raises the limit', (tester) async {
      final allocations = MockIncomeAllocationRepository();
      await allocations.addAllocation(const IncomeAllocation(
          id: '', transactionId: 't-tutor', use: IncomeUse.category, categoryId: 'c-groceries'));
      await pumpScreen(tester, location: '/budgets/b-groceries', allocations: allocations);

      expect(textOf(tester, 'budget-detail-limit'), 'of EGP 850.00'); // 350 + 500
      expect(find.text('+EGP 500.00 extra income'), findsOneWidget);
      expect(byKey('budget-detail-income-t-tutor'), findsOneWidget);
      expect(byKey('budget-detail-alert'), findsNothing); // 320 / 850 = 38%
    });

    testWidgets('opened from the overview; back returns to it', (tester) async {
      await pumpScreen(tester);
      await tester.tap(tile('b-mobile'));
      await tester.pumpAndSettle();
      expect(find.text('Mobile & Internet'), findsWidgets);
      expect(byKey('budget-detail-summary'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(byKey('budget-detail-summary'), findsNothing);
      expect(tile('b-mobile'), findsOneWidget);
    });

    testWidgets('edit from the detail screen (sheet has no second Delete)', (tester) async {
      await openDetail(tester, 'b-groceries');
      await tester.tap(byKey('budget-detail-edit'));
      await tester.pumpAndSettle();
      expect(find.text('Edit budget'), findsOneWidget);
      expect(byKey('budget-delete'), findsNothing);

      await tester.enterText(byKey('budget-limit'), '500');
      await tester.tap(byKey('budget-save'));
      await tester.pumpAndSettle();
      expect(textOf(tester, 'budget-detail-limit'), 'of EGP 500.00');
      expect(byKey('budget-detail-alert'), findsNothing); // 64%
    });

    testWidgets('delete asks first, then goes back to the overview', (tester) async {
      await pumpScreen(tester);
      await tester.tap(tile('b-food'));
      await tester.pumpAndSettle();

      await tester.tap(byKey('budget-detail-delete'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('budget-delete-cancel'));
      await tester.pumpAndSettle();
      expect(byKey('budget-detail-summary'), findsOneWidget); // still here

      await tester.tap(byKey('budget-detail-delete'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('budget-delete-confirm'));
      await tester.pumpAndSettle();
      expect(byKey('budget-detail-summary'), findsNothing);
      expect(tile('b-groceries'), findsOneWidget); // back on the overview
      expect(tile('b-food'), findsNothing);
    });

    testWidgets('wide screen: summary and transactions side by side', (tester) async {
      await pumpScreen(tester, location: '/budgets/b-groceries', logicalSize: landscape);
      expect(byKey('budget-detail-wide'), findsOneWidget);
      expect(tester.getTopLeft(find.text('Carrefour')).dx,
          greaterThan(tester.getTopLeft(byKey('budget-detail-summary')).dx + 300));
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders in Arabic', (tester) async {
      await pumpScreen(tester, location: '/budgets/b-groceries', locale: const Locale('ar'));
      expect(find.text('المعاملات'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('empty state', () {
    testWidgets('no spending yet', (tester) async {
      final repo = MockBudgetRepository(now: now);
      final health = await repo.addBudget(
          Budget(id: '', categoryId: 'c-health', month: now, limitAmount: 200));
      await openDetail(tester, health.id, budgets: repo);

      expect(textOf(tester, 'budget-detail-spent'), 'EGP 0.00');
      expect(byKey('budget-detail-no-txns'), findsOneWidget);
      expect(find.text('No spending in this budget yet.'), findsOneWidget);
      expect(find.text('EGP 28.57 a day for the next 7 days'), findsOneWidget); // 200 / 7
    });

    testWidgets('past month: no daily pace', (tester) async {
      final repo = MockBudgetRepository(now: now);
      final nov = await repo.addBudget(
          Budget(id: '', categoryId: 'c-food', month: DateTime(2026, 11), limitAmount: 600));
      await openDetail(tester, nov.id, budgets: repo);

      expect(find.text('November 2026'), findsOneWidget);
      expect(byKey('budget-detail-pace'), findsNothing);
      expect(byKey('budget-detail-no-txns'), findsOneWidget);
    });

    testWidgets("budget that doesn't exist: message and a way back", (tester) async {
      await openDetail(tester, 'nope');
      expect(byKey('budget-detail-not-found'), findsOneWidget);
      expect(byKey('budget-detail-edit'), findsNothing);

      await tester.tap(find.text('Back to budgets'));
      await tester.pumpAndSettle();
      expect(tile('b-overall'), findsOneWidget);
    });
  });

  group('error and loading states', () {
    testWidgets('error shows a message; Try again recovers', (tester) async {
      final repo = FlakyBudgetRepository();
      await openDetail(tester, 'b-groceries', budgets: repo);

      expect(byKey('budgets-error'), findsOneWidget);
      expect(byKey('budget-detail-edit'), findsNothing);

      await tester.tap(byKey('budgets-retry'));
      await tester.pumpAndSettle();
      expect(repo.detailWatches, 2);
      expect(byKey('budgets-error'), findsNothing);
      expect(textOf(tester, 'budget-detail-spent'), 'EGP 320.00');
    });

    testWidgets('loading shows a spinner', (tester) async {
      await pumpScreen(tester,
          location: '/budgets/b-groceries', budgets: SlowBudgetRepository(), settle: false);
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(byKey('budget-detail-summary'), findsNothing);
    });
  });
}
