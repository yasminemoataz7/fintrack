import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/sync/sync_providers.dart';
import '../../auth/logic/auth_providers.dart';
import '../../categories/data/category_models.dart';
import '../../categories/logic/category_providers.dart';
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

/// Everything the Budgets screen needs for [month], combined from budgets
/// (M3), extra-income decisions (M3), transactions (M2), categories and the
/// profile (M1).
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
    monthlyAllowance: profile.requireValue?.monthlyAllowance,
    allowanceDay: profile.requireValue?.allowanceDay,
  ));
});

/// Reloads the screen's data after an error. The profile is not reloaded on
/// purpose: that would send the router back to the splash screen.
void retryBudgetOverview(WidgetRef ref) {
  ref.invalidate(budgetsProvider);
  ref.invalidate(monthTransactionsProvider);
  ref.invalidate(pickableCategoriesProvider);
  ref.invalidate(incomeAllocationsProvider);
}
