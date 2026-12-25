import 'package:fintrack/features/budgets/data/income_allocation_models.dart';
import 'package:fintrack/features/budgets/data/mock_budget_repository.dart';
import 'package:fintrack/features/budgets/data/mock_income_allocation_repository.dart';
import 'package:fintrack/features/auth/data/auth_models.dart';
import 'package:fintrack/features/auth/data/mock_auth_service.dart';
import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/recurring/data/recurring_models.dart';
import 'package:fintrack/features/recurring/data/recurring_rule_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'budget_test_app.dart';

final tutoring = find.byKey(const Key('extra-income-t-tutor'));

String safeAmount(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('safe-to-spend-amount'))).data!;

/// Opens the decision sheet for the tutoring income and picks [option].
Future<void> decideTutoring(WidgetTester tester, String option) async {
  await tester.tap(tutoring);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('income-use')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('income-save')));
  await tester.pumpAndSettle();
}

/// Spending is 2830 of [allowance].
class _AllowanceProfiles extends MockProfileRepository {
  _AllowanceProfiles(this.allowance);
  final double allowance;

  @override
  Future<Profile?> getMyProfile() async => Profile(
      id: MockAuthService.demoUser.id,
      onboardingDone: true,
      monthlyAllowance: allowance,
      allowanceDay: 1);
}

/// One monthly expense due on Dec 28, before the allowance on Jan 1.
Future<MockRecurringRuleRepository> billOf(double amount) async {
  final repo = MockRecurringRuleRepository(seed: false);
  await repo.save(RecurringRule(
    id: '',
    walletId: 'w-bank',
    type: EntryType.expense,
    amount: amount,
    frequency: RecurringFrequency.monthly,
    nextRunAt: DateTime(2026, 12, 28, 12),
  ));
  return repo;
}

void main() {
  group('upcoming bills on the card', () {
    final bills = find.byKey(const Key('safe-to-spend-bills'));

    testWidgets('no bills → no line', (tester) async {
      await pumpScreen(tester);
      expect(bills, findsNothing);
    });

    testWidgets('shows the total and lowers the daily amount', (tester) async {
      await pumpScreen(tester, recurring: await billOf(100));
      expect(find.text('Upcoming bills: EGP 100.00'), findsOneWidget);
      expect(safeAmount(tester), 'EGP 10.00'); // (170 − 100) / 7
    });

    testWidgets('bills bigger than what is left are not called overspending', (tester) async {
      await pumpScreen(tester, recurring: await billOf(500));
      expect(safeAmount(tester), 'EGP 0.00');
      expect(find.text('7 days until your allowance'), findsOneWidget);
      expect(find.textContaining('over your allowance'), findsNothing);
    });

    testWidgets('real overspending warns, without counting the bills in it', (tester) async {
      await pumpScreen(tester,
          profiles: _AllowanceProfiles(2000), recurring: await billOf(500));
      expect(find.text("You're over your allowance by EGP 830.00"), findsOneWidget);
      expect(find.text('Upcoming bills: EGP 500.00'), findsOneWidget);
    });

    testWidgets('Arabic', (tester) async {
      await pumpScreen(tester, recurring: await billOf(100), locale: const Locale('ar'));
      expect(bills, findsOneWidget);
    });
  });

  group('phone landscape 800×360', () {
    for (final locale in const [Locale('en'), Locale('ar')]) {
      testWidgets('overview, detail and sheets fit ($locale)', (tester) async {
        const size = Size(800, 360);
        final list = find.byType(Scrollable).first;
        await pumpScreen(tester,
            logicalSize: size, locale: locale, recurring: await billOf(100));
        await tester.scrollUntilVisible(tile('b-overall'), 100, scrollable: list);
        await tester.ensureVisible(tile('b-overall'));
        await tester.pumpAndSettle();
        await tester.tap(tile('b-overall'));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('budget-limit')), findsOneWidget);
        await tester.tapAt(const Offset(5, 5)); // closes the sheet
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(tutoring, -100, scrollable: list);
        await tester.ensureVisible(tutoring);
        await tester.pumpAndSettle();
        await tester.tap(tutoring);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('income-use')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('budget detail fits ($locale)', (tester) async {
        await pumpScreen(tester,
            location: '/budgets/b-groceries', logicalSize: const Size(800, 360), locale: locale);
        expect(find.byKey(const Key('budget-detail-summary')), findsOneWidget);
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('normal state', () {
    testWidgets('the safe-to-spend card explains the number, in both languages', (tester) async {
      final explained = find.byKey(const Key('safe-to-spend-explained'));
      await pumpScreen(tester);
      expect(tester.widget<Text>(explained).data, contains("isn't your wallet balance"));
      await pumpScreen(tester, locale: const Locale('ar'));
      expect(tester.widget<Text>(explained).data, contains('مش رصيد محفظتك'));
    });

    testWidgets('no explanation without an allowance', (tester) async {
      await pumpScreen(tester, profiles: NoAllowanceProfiles());
      expect(find.byKey(const Key('safe-to-spend-explained')), findsNothing);
    });

    testWidgets('shows safe-to-spend, alerts and every budget', (tester) async {
      await pumpScreen(tester);

      expect(find.text('December 2026'), findsOneWidget);
      // (3000 − 2830) / 7 days until Jan 1
      expect(find.text('EGP 24.29'), findsOneWidget);
      expect(find.text('7 days until your allowance'), findsOneWidget);

      // overall 94%, groceries 91% → warning; mobile 125% → exceeded
      expect(find.text('3 budgets need attention'), findsOneWidget);
      for (final id in ['b-overall', 'b-food', 'b-groceries', 'b-transport', 'b-mobile']) {
        expect(tile(id), findsOneWidget);
      }
      expect(find.text('Over by EGP 30.00'), findsOneWidget); // mobile 150 / 120
      expect(find.text('91% used · EGP 30.00 left'), findsOneWidget); // groceries 320 / 350
      expect(find.text('EGP 420.00 left'), findsOneWidget); // food 180 / 600
      expect(find.byKey(const Key('budgets-fab')), findsOneWidget);
    });

    testWidgets('category budgets are listed most at-risk first', (tester) async {
      await pumpScreen(tester);
      final y = {
        for (final id in ['b-mobile', 'b-groceries', 'b-food', 'b-transport'])
          id: tester.getTopLeft(tile(id)).dy,
      };
      expect(y['b-mobile']! < y['b-groceries']!, isTrue);
      expect(y['b-groceries']! < y['b-food']!, isTrue);
      expect(y['b-food']! < y['b-transport']!, isTrue);
    });

    testWidgets('the goals icon opens the savings goals list', (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.byKey(const Key('budgets-goals')));
      await tester.pumpAndSettle();
      expect(find.text('Savings goals'), findsOneWidget);
      expect(find.byKey(const Key('goals-list')), findsOneWidget);
    });

    testWidgets('the bell icon opens the notification settings', (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.byKey(const Key('budgets-notifications')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('notif-list')), findsOneWidget);
    });

    testWidgets('tapping a category budget opens its detail screen', (tester) async {
      await pumpScreen(tester);
      await tester.tap(tile('b-groceries'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('budget-detail-summary')), findsOneWidget);
      expect(find.text('Carrefour'), findsOneWidget);
    });

    testWidgets('edit the overall budget in the sheet', (tester) async {
      await pumpScreen(tester);

      await tester.tap(tile('b-overall'));
      await tester.pumpAndSettle();
      expect(find.text('Edit budget'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('budget-limit')), '4000');
      await tester.tap(find.byKey(const Key('budget-save')));
      await tester.pumpAndSettle();

      expect(find.text('Edit budget'), findsNothing);
      expect(find.text('EGP 1,170.00 left'), findsOneWidget); // 2830 / 4000
      expect(find.text('2 budgets need attention'), findsOneWidget); // overall now ok
    });

    testWidgets('delete asks first; confirm removes the budget', (tester) async {
      await pumpScreen(tester);
      await tester.tap(tile('b-overall'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('budget-delete')));
      await tester.pumpAndSettle();

      expect(find.text('Delete this budget?'), findsOneWidget);
      expect(tile('b-overall'), findsOneWidget); // nothing deleted yet

      await tester.tap(find.byKey(const Key('budget-delete-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('Delete this budget?'), findsNothing);
      expect(find.text('Edit budget'), findsNothing);
      expect(tile('b-overall'), findsNothing);
    });

    testWidgets('cancelling the delete dialog keeps the budget', (tester) async {
      final repo = MockBudgetRepository(now: now);
      await pumpScreen(tester, budgets: repo);
      await tester.tap(tile('b-overall'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('budget-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('budget-delete-cancel')));
      await tester.pumpAndSettle();

      expect(find.text('Delete this budget?'), findsNothing);
      expect(find.text('Edit budget'), findsOneWidget); // sheet still open
      expect(await repo.getBudgets(now), hasLength(5));
    });

    testWidgets('portrait phone: one column', (tester) async {
      await pumpScreen(tester);
      expect(find.byKey(const Key('budgets-wide')), findsNothing);
      // Category list continues below the overall budget.
      expect(tester.getTopLeft(tile('b-mobile')).dy,
          greaterThan(tester.getTopLeft(tile('b-overall')).dy));
    });

    testWidgets('landscape / wide: summary and list side by side', (tester) async {
      await pumpScreen(tester, logicalSize: landscape);
      expect(find.byKey(const Key('budgets-wide')), findsOneWidget);
      final summaryX = tester.getTopLeft(find.byKey(const Key('safe-to-spend'))).dx;
      final listX = tester.getTopLeft(tile('b-mobile')).dx;
      expect(listX, greaterThan(summaryX + 300)); // right-hand column
      expect(tester.getTopLeft(tile('b-overall')).dx, summaryX); // overall stays left
      expect(tester.takeException(), isNull);
    });

    testWidgets('switching to last month hides safe-to-spend', (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.byKey(const Key('budgets-prev-month')));
      await tester.pumpAndSettle();
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.byKey(const Key('safe-to-spend')), findsNothing);
      expect(find.byKey(const Key('budgets-empty')), findsOneWidget);
    });

    testWidgets('no allowance in profile → hint instead of a number', (tester) async {
      await pumpScreen(tester, profiles: NoAllowanceProfiles());
      expect(find.textContaining('Add your allowance in Profile'), findsOneWidget);
      expect(find.byKey(const Key('safe-to-spend-amount')), findsNothing);
    });

    testWidgets('renders in Arabic', (tester) async {
      await pumpScreen(tester, locale: const Locale('ar'));
      expect(find.text('الميزانيات'), findsOneWidget);
      expect(find.text('الميزانية الكلية'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('default category names are Arabic everywhere on the screen', (tester) async {
      await pumpScreen(tester, locale: const Locale('ar'));
      expect(find.descendant(of: tile('b-groceries'), matching: find.text('بقالة')), findsOneWidget);
      expect(find.text('دروس خصوصية'), findsOneWidget); // the extra income
      for (final english in ['Groceries', 'Transport', 'Mobile & Internet', 'Tutoring']) {
        expect(find.textContaining(english), findsNothing);
      }
    });
  });

  group('empty state', () {
    testWidgets('shows the empty message and no FAB', (tester) async {
      await pumpScreen(tester, budgets: MockBudgetRepository(seed: false));
      expect(find.byKey(const Key('budgets-empty')), findsOneWidget);
      expect(find.text('No budgets for this month yet'), findsOneWidget);
      expect(find.byKey(const Key('budgets-fab')), findsNothing);
      // Safe-to-spend still shows for the current month.
      expect(find.byKey(const Key('safe-to-spend-amount')), findsOneWidget);
    });

    testWidgets('add the first budget from the empty state', (tester) async {
      await pumpScreen(tester, budgets: MockBudgetRepository(seed: false));

      await tester.tap(find.byKey(const Key('budgets-empty-add')));
      await tester.pumpAndSettle();
      expect(find.text('New budget'), findsOneWidget);

      // Validation: nothing picked, no amount.
      await tester.tap(find.byKey(const Key('budget-save')));
      await tester.pumpAndSettle();
      expect(find.text('Pick a category'), findsOneWidget);
      expect(find.text('Enter an amount'), findsOneWidget);

      await tester.tap(find.byKey(const Key('budget-category')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Food & Drinks').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('budget-limit')), '200');
      await tester.tap(find.byKey(const Key('budget-save')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('budgets-empty')), findsNothing);
      expect(find.text('Food & Drinks'), findsOneWidget);
      expect(find.text('90% used · EGP 20.00 left'), findsOneWidget); // 180 / 200
      expect(find.text('1 budget needs attention'), findsOneWidget);
    });
  });

  group('error and loading states', () {
    testWidgets('error shows a message; Try again recovers', (tester) async {
      final repo = FlakyBudgetRepository();
      await pumpScreen(tester, budgets: repo);

      expect(find.byKey(const Key('budgets-error')), findsOneWidget);
      expect(find.text("Couldn't load your budgets."), findsOneWidget);
      expect(find.byKey(const Key('budgets-fab')), findsNothing);

      await tester.tap(find.byKey(const Key('budgets-retry')));
      await tester.pumpAndSettle();

      expect(repo.watches, 2);
      expect(find.byKey(const Key('budgets-error')), findsNothing);
      expect(tile('b-overall'), findsOneWidget);
    });

    testWidgets('loading shows a spinner', (tester) async {
      await pumpScreen(tester, budgets: SlowBudgetRepository(), settle: false);
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byKey(const Key('budgets-empty')), findsNothing);
    });
  });

  group('extra income', () {
    testWidgets('undecided income is listed, not counted, and flagged', (tester) async {
      await pumpScreen(tester);
      expect(tutoring, findsOneWidget);
      expect(find.text('Not used yet · tap to choose'), findsOneWidget);
      expect(find.text('+EGP 500.00'), findsOneWidget);
      expect(find.text('EGP 500.00 extra income not counted yet'), findsOneWidget);
      expect(safeAmount(tester), 'EGP 24.29'); // unchanged: (3000 − 2830) / 7
    });

    testWidgets('saving without a choice asks for one', (tester) async {
      await pumpScreen(tester);
      await tester.tap(tutoring);
      await tester.pumpAndSettle();
      expect(find.text('How should we use EGP 500.00?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('income-save')));
      await tester.pumpAndSettle();
      expect(find.text('Choose how to use it'), findsOneWidget);
    });

    testWidgets('count toward safe-to-spend', (tester) async {
      final allocations = MockIncomeAllocationRepository();
      await pumpScreen(tester, allocations: allocations);
      await decideTutoring(tester, 'Safe-to-spend (anything)');

      // (3000 + 500 − 2830) / 7 days
      expect(safeAmount(tester), 'EGP 95.71');
      expect(find.text('Includes EGP 500.00 extra income'), findsOneWidget);
      expect(find.byKey(const Key('safe-to-spend-pending')), findsNothing);
      expect(find.text('Counted in safe-to-spend'), findsOneWidget);
      final saved = (await allocations.getAllocations()).single;
      expect(saved.transactionId, 't-tutor');
      expect(saved.use, IncomeUse.safeToSpend);
    });

    testWidgets('put toward a category budget', (tester) async {
      await pumpScreen(tester);
      await decideTutoring(tester, 'Food & Drinks budget');

      // Food limit 600 + 500; its 180 spending is paid by the income, so
      // safe-to-spend = (3000 − 2830 + 180) / 7.
      expect(find.text('Added to the Food & Drinks budget'), findsOneWidget);
      expect(find.text('+EGP 500.00 extra income'), findsOneWidget);
      expect(find.text('EGP 180.00 of EGP 1,100.00'), findsOneWidget);
      expect(find.text('EGP 920.00 left'), findsOneWidget);
      expect(safeAmount(tester), 'EGP 50.00');
      expect(find.byKey(const Key('safe-to-spend-extra')), findsNothing);
    });

    testWidgets('a decision can be changed later', (tester) async {
      final allocations = MockIncomeAllocationRepository();
      await pumpScreen(tester, allocations: allocations);
      await decideTutoring(tester, 'Safe-to-spend (anything)');
      await decideTutoring(tester, 'Food & Drinks budget');

      expect(safeAmount(tester), 'EGP 50.00');
      final all = await allocations.getAllocations();
      expect(all, hasLength(1)); // updated, not added twice
      expect(all.single.categoryId, 'c-food');
    });

    testWidgets('no category budgets → only safe-to-spend, with a hint', (tester) async {
      await pumpScreen(tester, budgets: MockBudgetRepository(seed: false));
      await tester.tap(tutoring);
      await tester.pumpAndSettle();
      expect(find.text('Set a category budget to put money toward it.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('income-use')));
      await tester.pumpAndSettle();
      expect(find.text('Food & Drinks budget'), findsNothing);
      expect(find.text('Safe-to-spend (anything)'), findsWidgets);
    });

    testWidgets('past months have nothing to decide', (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.byKey(const Key('budgets-prev-month')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('extra-income')), findsNothing);
    });
  });
}
