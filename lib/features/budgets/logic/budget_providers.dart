//connects screens to data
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

/// bn5tar el data ely el budget hyshtghl byha: real wla fake
/// ala hsb el USE_MOCKS= true wla false
final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {//ref:el tools ely provider hy2ra beha providers eltnya 
  if (ref.watch(useMocksProvider)) return MockBudgetRepository();//lw mock mode, raga3 el data el fake /useMocksProvider elvalue bt3toh T/F
  return LocalBudgetRepository(ref.watch(syncedTableProvider('budgets')));
  //lw mesh mock, raga3 el data el real (3al mobile w bt-sync m3 Supabase)
});

// nfs ely fo2 bs le extra income: fake wala real
final incomeAllocationRepositoryProvider = Provider<IncomeAllocationRepository>((ref) {
  if (ref.watch(useMocksProvider)) return MockIncomeAllocationRepository();
  return LocalIncomeAllocationRepository(ref.watch(syncedTableProvider('income_allocations')));
});

// bygeb kol qrarat el extra income w by-update lw7do
final incomeAllocationsProvider = StreamProvider<List<IncomeAllocation>>( //data btupdate lwhdha we el screen bttghyr /stream for async data
  (ref) => ref.watch(incomeAllocationRepositoryProvider).watchAllocations(),//bngeb qrarat elextra income mn el repo, w nupdate lw et8ayaret
);

/// It gives the app the current date and time. 
/// We put it in a provider so tests can set a fixed date..
final budgetClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

///btgbly all budgets bta3t shr mo3yn we lw fe updates bttghyr ala tol
final budgetsProvider = StreamProvider.family<List<Budget>, DateTime>(//family:btkhly el provider ykhod input
  (ref, month) => ref.watch(budgetRepositoryProvider).watchBudgets(monthOf(month)),
);

/// btrg3 one budget by its id, or null if it was deleted.
final budgetProvider = StreamProvider.family<Budget?, String>(
  (ref, id) => ref.watch(budgetRepositoryProvider).watchBudget(id),//btgyb el budget
);

/// Everything the Budgets screen needs for spcefic [month], combined from budgets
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
  // lw akher masroof kan el shahr ely fat, hat transaction
  AsyncValue<List<AppTransaction>> earlierTxns = const AsyncData([]);// ebda2 b list fadya
  final day = profile.valueOrNull?.allowanceDay;// yom el masroof
  if (monthOf(now) == month && day != null) {// bngeeb masareef el shahr elly fat lw lsa ma7soba 3al masroof el 7aly
    final start = monthOf(previousAllowanceDate(now, day));// akher masroof kan fe anhy shahr
    if (start != month) earlierTxns = ref.watch(monthTransactionsProvider(start));
  }// shahr tany: hat 3amaleyato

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
  // lw fe error aw data lsa bt7ammel
  for (final s in sources) {
    if (s.hasError) return AsyncError(s.error!, s.stackTrace ?? StackTrace.current);
  }
  if (sources.any((s) => !s.hasValue)) return const AsyncLoading();

  // kol el data gahza, ne7seb w nraga3 el natiga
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

/// It gets one budget and its transactions, and prepares the budget detail screen.
final budgetDetailProvider = Provider.family<AsyncValue<BudgetDetail?>, String>((ref, id) {
  final budget = ref.watch(budgetProvider(id));//bgyb el page bl id
  if (budget.hasError) return AsyncError(budget.error!, budget.stackTrace ?? StackTrace.current);//lw hsl error w2f
  if (!budget.hasValue) return const AsyncLoading();//we lw lsa mfesh data wslt 23ml loading
  final b = budget.requireValue;//lw el data wslt bhtha fe b
  if (b == null) return const AsyncData(null);//lw mfesh budget bl id da rg3 null

  // Same sources as the overview, so both screens always agree.
  final overview = ref.watch(budgetOverviewProvider(b.month));//hat arkam shahr el budget
  final txns = ref.watch(monthTransactionsProvider(b.month));// hat kol 3amaleyat el shahr
  if (overview.hasError) return AsyncError(overview.error!, overview.stackTrace ?? StackTrace.current);// raga3 el error /stacktrace bt2ol error mkano fen
  if (!overview.hasValue || !txns.hasValue) return const AsyncLoading();

  return AsyncData(buildBudgetDetail(//bthsb srft kam we fadl kam
    overview: overview.requireValue,//btgy el data
    budget: b,
    monthTxns: txns.requireValue,
    now: ref.watch(budgetClockProvider)(),//btshof el sa3a kam ashan tdyny time
  ));
});

///Forecast =by2oly lw fdlt asrf blmo3dl da hwsl kam le akher el shar
///akono bydyny alert lmsryfy
/// el m3lomat ely m7tagenha ashan n3mel forecast
/// typedef ashn byshyl kza data fe qyma whda
typedef BudgetForecastRequest = ({DateTime month, String? categoryId, double? limit});


/// "It takes a month, category and limit, gets the transactions, 
/// and uses M5's forecast to predict month-end spending."
final budgetForecastProvider = Provider.autoDispose //provider bytms7 lw mafish 7d byst5dmo
    .family<AsyncValue<SpendingForecastResult>, BudgetForecastRequest>((ref, request) {
  final now = ref.watch(budgetClockProvider)();//yshof date of today ashan 23rf 3da kam yom mn el shr
  return ref.watch(reportTransactionsProvider).whenData(//hat el trans, w lw waslet kamel
        (transactions) => SpendingForecast.forMonth(
          month: request.month,// anhy shahr
          transactions: transactions,// el trans ely han7sb mnha
          asOf: now,// 27seb l7ad el naharda
          budgetLimit: request.limit,
          categoryId: request.categoryId, // category mo3yn (momken null = el kol)
        ),
      );
});

/// Reloads the screen's data after an error. 
/// When there is an error and the user taps retry, it reloads the screen's data. 
/// The profile is not reloaded, to avoid going back to the splash screen."
/// invalidate= m3nha hat el data tany 
void retryBudgetOverview(WidgetRef ref) {//WidgetRef ref: tool ely el screen btklm beha el provider
  ref.invalidate(budgetsProvider);//all budget | take id
  ref.invalidate(monthTransactionsProvider);
  ref.invalidate(pickableCategoriesProvider);
  ref.invalidate(incomeAllocationsProvider);//extra income
  ref.invalidate(recurringRulesProvider);//bills
  ref.invalidate(budgetProvider);//one budget | take month 
  ref.invalidate(reportTransactionsProvider);//forcast
}
