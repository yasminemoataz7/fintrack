import 'dart:async';

import 'package:fintrack/core/providers.dart';
import 'package:fintrack/core/theme/app_theme.dart';
import 'package:fintrack/features/auth/data/auth_models.dart';
import 'package:fintrack/features/auth/data/auth_service.dart';
import 'package:fintrack/features/auth/data/mock_auth_service.dart';
import 'package:fintrack/features/auth/logic/auth_providers.dart';
import 'package:fintrack/features/budgets/data/budget_models.dart';
import 'package:fintrack/features/budgets/data/income_allocation_models.dart';
import 'package:fintrack/features/budgets/data/mock_income_allocation_repository.dart';
import 'package:fintrack/features/budgets/data/mock_budget_repository.dart';
import 'package:fintrack/features/budgets/logic/budget_providers.dart';
import 'package:fintrack/features/budgets/ui/budgets_screen.dart';
import 'package:fintrack/features/transactions/data/mock_transaction_repository.dart';
import 'package:fintrack/features/transactions/logic/transaction_providers.dart';
import 'package:fintrack/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pinned "today". Mock transactions are all in December 2026, spending
/// 2830 EGP: food 180, groceries 320, transport 60, mobile 150, rent 2000,
/// education 120. Extra income: tutoring 500 on Dec 21 (undecided).
/// Mock profile: allowance 3000 on day 1.
final now = DateTime(2026, 12, 25, 12);

/// Fails the first time it is watched, then works (for "Try again").
class FlakyBudgetRepository extends MockBudgetRepository {
  FlakyBudgetRepository() : super(now: now);
  int watches = 0;

  @override
  Stream<List<Budget>> watchBudgets(DateTime month) {
    watches++;
    if (watches == 1) return Stream.error(Exception('network down'));
    return super.watchBudgets(month);
  }
}

/// Never emits (for the loading state).
class SlowBudgetRepository extends MockBudgetRepository {
  SlowBudgetRepository() : super(seed: false);
  final _never = StreamController<List<Budget>>();

  @override
  Stream<List<Budget>> watchBudgets(DateTime month) => _never.stream;
}

/// A tall portrait phone (tall so every tile is built without scrolling).
const phone = Size(360, 2000);

/// A phone in landscape / small tablet: wider than the 600 px breakpoint.
const landscape = Size(900, 1200);

Future<void> pumpScreen(
  WidgetTester tester, {
  MockBudgetRepository? budgets,
  ProfileRepository? profiles,
  MockIncomeAllocationRepository? allocations,
  Locale locale = const Locale('en'),
  bool settle = true,
  Size logicalSize = phone,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = logicalSize * 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(ProviderScope(
    overrides: [
      useMocksProvider.overrideWithValue(true),
      budgetClockProvider.overrideWithValue(() => now),
      transactionRepositoryProvider.overrideWithValue(MockTransactionRepository(now: now)),
      budgetRepositoryProvider.overrideWithValue(budgets ?? MockBudgetRepository(now: now)),
      if (profiles != null) profileRepositoryProvider.overrideWithValue(profiles),
      if (allocations != null) incomeAllocationRepositoryProvider.overrideWithValue(allocations),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const BudgetsScreen(),
    ),
  ));
  if (settle) await tester.pumpAndSettle();
}

/// Profile without allowance info (e.g. skipped / older account).
class NoAllowanceProfiles extends MockProfileRepository {
  @override
  Future<Profile?> getMyProfile() async =>
      Profile(id: MockAuthService.demoUser.id, onboardingDone: true);
}

Finder tile(String id) => find.byKey(Key('budget-tile-$id'));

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

void main() {
  group('normal state', () {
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

    testWidgets('edit a budget limit', (tester) async {
      final repo = MockBudgetRepository(now: now);
      await pumpScreen(tester, budgets: repo);

      await tester.tap(tile('b-mobile'));
      await tester.pumpAndSettle();
      expect(find.text('Edit budget'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('budget-limit')), '200');
      await tester.tap(find.byKey(const Key('budget-save')));
      await tester.pumpAndSettle();

      expect(find.text('Edit budget'), findsNothing);
      expect(find.text('EGP 50.00 left'), findsOneWidget); // 150 / 200
      expect(find.text('2 budgets need attention'), findsOneWidget);
    });

    testWidgets('delete asks first; confirm removes the budget', (tester) async {
      await pumpScreen(tester);
      await tester.tap(tile('b-food'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('budget-delete')));
      await tester.pumpAndSettle();

      expect(find.text('Delete this budget?'), findsOneWidget);
      expect(tile('b-food'), findsOneWidget); // nothing deleted yet

      await tester.tap(find.byKey(const Key('budget-delete-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('Delete this budget?'), findsNothing);
      expect(find.text('Edit budget'), findsNothing);
      expect(tile('b-food'), findsNothing);
    });

    testWidgets('cancelling the delete dialog keeps the budget', (tester) async {
      final repo = MockBudgetRepository(now: now);
      await pumpScreen(tester, budgets: repo);
      await tester.tap(tile('b-food'));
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
