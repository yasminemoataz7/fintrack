import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/sync/sync_providers.dart';
import '../../auth/logic/auth_providers.dart';
import '../../categories/data/category_models.dart';
import '../../categories/logic/category_providers.dart';
import '../../recurring/data/recurring_models.dart';
import '../../recurring/logic/recurring_providers.dart';
import '../../reports/data/forecast_models.dart';
import '../../reports/logic/report_providers.dart';
import '../../reports/logic/spending_forecast.dart';
import '../../transactions/data/transaction_models.dart';
import '../../transactions/logic/transaction_providers.dart';
import '../data/budget_models.dart';
import '../data/budget_repository.dart';
import '../data/income_allocation_models.dart';
import '../data/income_allocation_repository.dart';
import '../data/local_income_allocation_repository.dart';
import '../data/local_budget_repository.dart';
import '../data/mock_budget_repository.dart';
import '../data/mock_income_allocation_repository.dart';
import 'budget_calculator.dart';

/// Mock in mock mode / tests; otherwise offline-first, synced to Supabase.
final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  if (ref.watch(useMocksProvider)) return MockBudgetRepository();
  return LocalBudgetRepository(ref.watch(syncedTableProvider('budgets')));
});

/// What the student did with extra income. Same mock / offline-first split.
final incomeAllocationRepositoryProvider = Provider<IncomeAllocationRepository>((ref) {
  if (ref.watch(useMocksProvider)) return MockIncomeAllocationRepository();
  return LocalIncomeAllocationRepository(ref.watch(syncedTableProvider('income_allocations')));
});

final incomeAllocationsProvider = StreamProvider<List<IncomeAllocation>>(
  (ref) => ref.watch(incomeAllocationRepositoryProvider).watchAllocations(),
);

/// "Now". Tests override it to pin today's date.
final budgetClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Budgets of one month: ref.watch(budgetsProvider(DateTime(2026, 12)))
final budgetsProvider = StreamProvider.family<List<Budget>, DateTime>(
  (ref, month) => ref.watch(budgetRepositoryProvider).watchBudgets(monthOf(month)),
);

/// One budget by id; null once deleted.
final budgetProvider = StreamProvider.family<Budget?, String>(
  (ref, id) => ref.watch(budgetRepositoryProvider).watchBudget(id),
);

/// Everything the Budgets screen needs for [month], combined from budgets
/// (M3), extra-income decisions (M3), transactions and recurring rules (M2),
/// categories and the profile (M1).
/// Loading if any source is still loading; error if any source failed.
final budgetOverviewProvider =
    Provider.family<AsyncValue<BudgetOverview>, DateTime>((ref, month) {
  final now = ref.watch(budgetClockProvider)();
  final budgets = ref.watch(budgetsProvider(month));
  final monthTxns = ref.watch(monthTransactionsProvider(month));
  final categories = ref.watch(pickableCategoriesProvider(EntryType.expense));
  final incomeCategories = ref.watch(pickableCategoriesProvider(EntryType.income));
  final allocations = ref.watch(incomeAllocationsProvider);
  final profile = ref.watch(myProfileProvider);
  // Upcoming bills only matter for safe-to-spend, so only this month needs them.
  final AsyncValue<List<RecurringRule>> rules =
      monthOf(now) == month ? ref.watch(recurringRulesProvider) : const AsyncData([]);

  // Safe-to-spend counts spending since the last allowance, which may have
  // started in the previous calendar month.
  AsyncValue<List<AppTransaction>> earlierTxns = const AsyncData([]);
  final day = profile.valueOrNull?.allowanceDay;
  if (monthOf(now) == month && day != null) {
    final start = monthOf(previousAllowanceDate(now, day));
    if (start != month) earlierTxns = ref.watch(monthTransactionsProvider(start));
  }

  final sources = <AsyncValue<Object?>>[
    budgets,
    monthTxns,
    categories,
    incomeCategories,
    allocations,
    profile,
    earlierTxns,
    rules,
  ];
  for (final s in sources) {
    if (s.hasError) return AsyncError(s.error!, s.stackTrace ?? StackTrace.current);
  }
  if (sources.any((s) => !s.hasValue)) return const AsyncLoading();

  return AsyncData(buildOverview(
    month: month,
    now: now,
    budgets: budgets.requireValue,
    monthTxns: monthTxns.requireValue,
    periodTxns: [...earlierTxns.requireValue, ...monthTxns.requireValue],
    expenseCategories: categories.requireValue,
    incomeCategories: incomeCategories.requireValue,
    allocations: allocations.requireValue,
    recurringRules: rules.requireValue,
    monthlyAllowance: profile.requireValue?.monthlyAllowance,
    allowanceDay: profile.requireValue?.allowanceDay,
  ));
});

/// The detail screen for one budget: its month's overview plus the
/// transactions behind it. Data(null) = the budget no longer exists.
final budgetDetailProvider = Provider.family<AsyncValue<BudgetDetail?>, String>((ref, id) {
  final budget = ref.watch(budgetProvider(id));
  if (budget.hasError) return AsyncError(budget.error!, budget.stackTrace ?? StackTrace.current);
  if (!budget.hasValue) return const AsyncLoading();
  final b = budget.requireValue;
  if (b == null) return const AsyncData(null);

  // Same sources as the overview, so both screens always agree.
  final overview = ref.watch(budgetOverviewProvider(b.month));
  final txns = ref.watch(monthTransactionsProvider(b.month));
  if (overview.hasError) return AsyncError(overview.error!, overview.stackTrace ?? StackTrace.current);
  if (!overview.hasValue || !txns.hasValue) return const AsyncLoading();

  return AsyncData(buildBudgetDetail(
    overview: overview.requireValue,
    budget: b,
    monthTxns: txns.requireValue,
    now: ref.watch(budgetClockProvider)(),
  ));
});

/// What to forecast: a month, optionally one category, optionally a limit to
/// compare with (EGP). A record, so equal requests share one provider.
typedef BudgetForecastRequest = ({DateTime month, String? categoryId, double? limit});

/// How [request]'s month is expected to end, from M5's
/// SpendingForecast.forMonth() (no formula of our own). Uses the same
/// transaction stream as Reports and M3's clock, so tests can pin "today".
final budgetForecastProvider = Provider.autoDispose
    .family<AsyncValue<SpendingForecastResult>, BudgetForecastRequest>((ref, request) {
  final now = ref.watch(budgetClockProvider)();
  return ref.watch(reportTransactionsProvider).whenData(
        (transactions) => SpendingForecast.forMonth(
          month: request.month,
          transactions: transactions,
          asOf: now,
          budgetLimit: request.limit,
          categoryId: request.categoryId,
        ),
      );
});

/// Reloads the screen's data after an error. The profile is not reloaded on
/// purpose: that would send the router back to the splash screen.
void retryBudgetOverview(WidgetRef ref) {
  ref.invalidate(budgetsProvider);
  ref.invalidate(monthTransactionsProvider);
  ref.invalidate(pickableCategoriesProvider);
  ref.invalidate(incomeAllocationsProvider);
  ref.invalidate(recurringRulesProvider);
  ref.invalidate(budgetProvider);
  ref.invalidate(reportTransactionsProvider);
}
