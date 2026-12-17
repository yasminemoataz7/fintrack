import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../budgets/data/budget_models.dart';
import '../../budgets/logic/budget_providers.dart';
import '../data/forecast_models.dart';
import 'report_providers.dart';
import 'spending_forecast.dart';

/// "Now" for the forecasts and unusual-day checks. Tests override it to pin
/// today's date.
final forecastClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// The overall (all-spending) budget limit of [month] in EGP, from M3's
/// budgets. Data(null) means no overall budget is set for that month.
final overallBudgetLimitProvider =
    Provider.autoDispose.family<AsyncValue<double?>, DateTime>((ref, month) {
  final budgets = ref.watch(budgetsProvider(monthOf(month)));

  return budgets.whenData(
    (items) => items.where((b) => b.isOverall).firstOrNull?.limitAmount,
  );
});

/// How the current calendar month is expected to end.
///
/// Reuses the shared Reports transaction stream, so it opens no extra
/// database subscription.
final currentMonthForecastProvider =
    Provider.autoDispose<AsyncValue<SpendingForecastResult>>((ref) {
  final now = ref.watch(forecastClockProvider)();
  final month = DateTime(now.year, now.month);

  final transactions = ref.watch(reportTransactionsProvider);
  final budget = ref.watch(overallBudgetLimitProvider(month));

  return _combine(
    transactions,
    budget,
    (items, limit) => SpendingForecast.forMonth(
      month: month,
      transactions: items,
      asOf: now,
      budgetLimit: limit,
    ),
  );
});

/// Expected spending for next calendar month, from previous full months.
final nextMonthForecastProvider =
    Provider.autoDispose<AsyncValue<NextMonthForecastResult>>((ref) {
  final now = ref.watch(forecastClockProvider)();
  final nextMonth = DateTime(now.year, now.month + 1);

  final transactions = ref.watch(reportTransactionsProvider);
  final budget = ref.watch(overallBudgetLimitProvider(nextMonth));

  return _combine(
    transactions,
    budget,
    (items, limit) => SpendingForecast.forNextMonth(
      transactions: items,
      asOf: now,
      budgetLimit: limit,
    ),
  );
});

/// Error if either source failed, loading until both have data.
AsyncValue<R> _combine<A, B, R>(
  AsyncValue<A> a,
  AsyncValue<B> b,
  R Function(A a, B b) build,
) {
  if (a.hasError) {
    return AsyncError(a.error!, a.stackTrace ?? StackTrace.current);
  }
  if (b.hasError) {
    return AsyncError(b.error!, b.stackTrace ?? StackTrace.current);
  }
  if (!a.hasValue || !b.hasValue) return const AsyncLoading();

  return AsyncData(build(a.requireValue, b.requireValue));
}
