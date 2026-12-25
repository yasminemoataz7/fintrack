import 'dart:async';

import 'package:fintrack/core/providers.dart';
import 'package:fintrack/core/router/routes.dart';
import 'package:fintrack/core/theme/app_theme.dart';
import 'package:fintrack/features/auth/data/auth_models.dart';
import 'package:fintrack/features/auth/data/auth_service.dart';
import 'package:fintrack/features/auth/data/mock_auth_service.dart';
import 'package:fintrack/features/auth/logic/auth_providers.dart';
import 'package:fintrack/features/budgets/data/budget_models.dart';
import 'package:fintrack/features/budgets/data/mock_budget_repository.dart';
import 'package:fintrack/features/budgets/data/mock_income_allocation_repository.dart';
import 'package:fintrack/features/budgets/logic/budget_providers.dart';
import 'package:fintrack/features/budgets/ui/budget_detail_screen.dart';
import 'package:fintrack/features/budgets/ui/budgets_screen.dart';
import 'package:fintrack/features/goals/ui/goals_screen.dart';
import 'package:fintrack/features/notifications/ui/notification_settings_screen.dart';
import 'package:fintrack/features/recurring/data/recurring_rule_repository.dart';
import 'package:fintrack/features/recurring/logic/recurring_providers.dart';
import 'package:fintrack/features/transactions/data/mock_transaction_repository.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:fintrack/features/transactions/logic/transaction_providers.dart';
import 'package:fintrack/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

// Shared setup for the Budgets overview and budget detail widget tests.

/// Pinned "today". Mock transactions are all in December 2026, spending
/// 2830 EGP: food 180 (Koshary 85 on Dec 10, Talabat 95 on Dec 24),
/// groceries 320 (Carrefour, Dec 19), transport 60, mobile 150, rent 2000,
/// education 120. Extra income: tutoring 500 on Dec 21 (undecided).
/// Mock budgets: overall 3000, food 600, groceries 350, transport 300,
/// mobile 120. Mock profile: allowance 3000 on day 1. 7 days left in Dec.
final now = DateTime(2026, 12, 25, 12);

/// Each stream fails the first time it is watched, then works (for "Try again").
class FlakyBudgetRepository extends MockBudgetRepository {
  FlakyBudgetRepository() : super(now: now);
  int watches = 0;
  int detailWatches = 0;

  @override
  Stream<List<Budget>> watchBudgets(DateTime month) {
    watches++;
    if (watches == 1) return Stream.error(Exception('network down'));
    return super.watchBudgets(month);
  }

  @override
  Stream<Budget?> watchBudget(String id) {
    detailWatches++;
    if (detailWatches == 1) return Stream.error(Exception('network down'));
    return super.watchBudget(id);
  }
}

/// Never emits (for the loading state).
class SlowBudgetRepository extends MockBudgetRepository {
  SlowBudgetRepository() : super(seed: false);
  final _never = StreamController<List<Budget>>();
  final _neverOne = StreamController<Budget?>();

  @override
  Stream<List<Budget>> watchBudgets(DateTime month) => _never.stream;

  @override
  Stream<Budget?> watchBudget(String id) => _neverOne.stream;
}

/// Profile without allowance info (e.g. skipped / older account).
class NoAllowanceProfiles extends MockProfileRepository {
  @override
  Future<Profile?> getMyProfile() async =>
      Profile(id: MockAuthService.demoUser.id, onboardingDone: true);
}

/// Transactions where only the last few days are known to the forecast
/// (it reads watchAll), so it has too little history to project.
/// Month views (budgets, safe-to-spend) still see everything.
class RecentOnlyTransactions extends MockTransactionRepository {
  RecentOnlyTransactions() : super(now: now);

  @override
  Stream<List<AppTransaction>> watchAll() => super
      .watchAll()
      .map((all) => all.where((t) => t.occurredAt.isAfter(now.subtract(const Duration(days: 4)))).toList());
}

/// A tall portrait phone (tall so every tile is built without scrolling).
const phone = Size(360, 2000);

/// A phone in landscape / small tablet: wider than the 600 px breakpoint.
const landscape = Size(900, 1200);

/// Pumps the Budgets tab with the real routes (/budgets and
/// /budgets/:budgetId), starting at [location].
Future<void> pumpScreen(
  WidgetTester tester, {
  String location = Routes.budgets,
  MockBudgetRepository? budgets,
  ProfileRepository? profiles,
  MockIncomeAllocationRepository? allocations,
  MockRecurringRuleRepository? recurring,
  MockTransactionRepository? transactions,
  Locale locale = const Locale('en'),
  bool settle = true,
  Size logicalSize = phone,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = logicalSize * 3;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(
        path: Routes.budgets,
        builder: (_, __) => const BudgetsScreen(),
        routes: [
          GoRoute(path: 'goals', builder: (_, __) => const GoalsScreen()),
          GoRoute(path: 'notifications', builder: (_, __) => const NotificationSettingsScreen()),
          GoRoute(
            path: ':budgetId',
            builder: (_, state) => BudgetDetailScreen(budgetId: state.pathParameters['budgetId']!),
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(ProviderScope(
    overrides: [
      useMocksProvider.overrideWithValue(true),
      budgetClockProvider.overrideWithValue(() => now),
      transactionRepositoryProvider.overrideWithValue(transactions ?? MockTransactionRepository(now: now)),
      budgetRepositoryProvider.overrideWithValue(budgets ?? MockBudgetRepository(now: now)),
      // No bills by default: the mock ones are dated from the real clock, not [now].
      recurringRuleRepositoryProvider
          .overrideWithValue(recurring ?? MockRecurringRuleRepository(seed: false)),
      if (profiles != null) profileRepositoryProvider.overrideWithValue(profiles),
      if (allocations != null) incomeAllocationRepositoryProvider.overrideWithValue(allocations),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      theme: AppTheme.light,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    ),
  ));
  if (settle) await tester.pumpAndSettle();
}

Finder tile(String id) => find.byKey(Key('budget-tile-$id'));
