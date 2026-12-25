import 'package:fintrack/features/budgets/data/mock_budget_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'budget_test_app.dart';

Finder byKey(String key) => find.byKey(Key(key));

String textOf(WidgetTester tester, String key) => tester.widget<Text>(byKey(key)).data!;

// Pinned "today" is Dec 25 (see budget_test_app.dart). The first mock
// transaction is on Dec 5, so the forecast looks at Dec 11–24 (14 days):
//   spent so far            2830
//   spent in the 14 days     745  (60 + 150 + 320 + 120 + 95) → 53.21 a day
//   projected               2830 + 745 / 14 × 6 days left = 3149.29
//   overall budget          3000 → 149.29 over
void main() {
  group('forecast card on the Budgets screen', () {
    testWidgets('shows the month-end estimate and how it compares with the budget', (tester) async {
      await pumpScreen(tester);

      expect(byKey('budget-forecast-card'), findsOneWidget);
      expect(find.text('Month-end forecast'), findsOneWidget);
      expect(textOf(tester, 'budget-forecast-projected'), 'EGP 3,149.29');
      expect(find.text('EGP 149.29 over budget'), findsOneWidget);
      expect(find.text('Spent so far: EGP 2,830.00 · 6 days left'), findsOneWidget);
      expect(find.text('Based on an average of EGP 53.21 a day over the last 14 days'), findsOneWidget);
      expect(byKey('budget-forecast-insufficient'), findsNothing);
    });

    testWidgets('sits under safe-to-spend, above the budgets', (tester) async {
      await pumpScreen(tester);
      final safe = tester.getTopLeft(byKey('safe-to-spend')).dy;
      final card = tester.getTopLeft(byKey('budget-forecast-card')).dy;
      final overall = tester.getTopLeft(tile('b-overall')).dy;
      expect(safe, lessThan(card));
      expect(card, lessThan(overall));
    });

    testWidgets('too little history → says so, no estimate', (tester) async {
      await pumpScreen(tester, transactions: RecentOnlyTransactions());

      expect(byKey('budget-forecast-insufficient'), findsOneWidget);
      expect(find.textContaining('at least 7 days of history'), findsOneWidget);
      expect(byKey('budget-forecast-projected'), findsNothing);
      expect(byKey('budget-forecast-budget'), findsNothing);
    });

    testWidgets('no overall budget → estimate without a budget line', (tester) async {
      await pumpScreen(tester, budgets: MockBudgetRepository(seed: false));

      expect(textOf(tester, 'budget-forecast-projected'), 'EGP 3,149.29');
      expect(byKey('budget-forecast-budget'), findsNothing);
    });

    testWidgets('last month: no forecast card', (tester) async {
      await pumpScreen(tester);
      await tester.tap(byKey('budgets-prev-month'));
      await tester.pumpAndSettle();
      expect(find.text('November 2026'), findsOneWidget);
      expect(byKey('budget-forecast-card'), findsNothing);
    });

    testWidgets('wide screen: card is in the summary column', (tester) async {
      await pumpScreen(tester, logicalSize: landscape);
      expect(byKey('budgets-wide'), findsOneWidget);
      expect(byKey('budget-forecast-card'), findsOneWidget);
      expect(tester.getTopLeft(byKey('budget-forecast-card')).dx,
          tester.getTopLeft(byKey('safe-to-spend')).dx);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Arabic (right to left) draws without overflow', (tester) async {
      await pumpScreen(tester, locale: const Locale('ar'));
      expect(find.text('توقع آخر الشهر'), findsOneWidget);
      expect(byKey('budget-forecast-projected'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
