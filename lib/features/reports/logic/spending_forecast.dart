import '../../categories/data/category_models.dart';
import '../../transactions/data/transaction_models.dart';
import '../data/forecast_models.dart';

/// Spending prediction (M5 → used by Reports and M3 budgets).
///
/// [forMonth] predicts how the current month will end; [forNextMonth]
/// predicts next month from previous complete months.
///
/// [forMonth] method: a moving average of daily spending.
///
///   projected = spent so far this month
///             + (average daily spending over the last [windowDays] complete
///                days) × (days left in the month after today)
///
/// The window may reach back into the previous month, so the estimate is
/// steady at the start of a month. Today is not a complete day: its spending
/// counts in "spent so far" but not in the daily average. History starts at
/// the first recorded transaction; days before that are unknown, not zero.
/// With fewer than [minHistoryDays] complete days of history the status is
/// [ForecastStatus.insufficientData].
///
/// Pure Dart: no Flutter, no storage, the clock is passed in as [asOf].
class SpendingForecast {
  const SpendingForecast._();

  /// Days of history the daily average looks back over.
  static const int windowDays = 14;

  /// Fewest complete days of history needed to project.
  static const int minHistoryDays = 7;

  /// Forecasts total expenses for the calendar month of [month].
  ///
  /// [budgetLimit] (EGP) adds a budget comparison; null means no budget.
  /// [categoryId] limits the forecast to one category; null means all
  /// expenses. Income and transactions dated after [asOf] are ignored.
  static SpendingForecastResult forMonth({
    required DateTime month,
    required Iterable<AppTransaction> transactions,
    required DateTime asOf,
    double? budgetLimit,
    String? categoryId,
  }) {
    final monthStart = DateTime(month.year, month.month);
    final nextMonth = DateTime(month.year, month.month + 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final today = DateTime(asOf.year, asOf.month, asOf.day);
    final limit = budgetLimit == null ? null : _toPiasters(budgetLimit);

    // Recorded history begins with the earliest transaction of any kind,
    // and never counts anything dated after asOf.
    DateTime? firstDay;
    final expenses = <_Expense>[];
    for (final transaction in transactions) {
      final date = transaction.occurredAt.toLocal();
      if (date.isAfter(asOf)) continue;

      final day = DateTime(date.year, date.month, date.day);
      if (firstDay == null || day.isBefore(firstDay)) firstDay = day;

      if (transaction.type != EntryType.expense) continue;
      if (categoryId != null && transaction.categoryId != categoryId) continue;
      expenses.add(_Expense(day, _toPiasters(transaction.amount)));
    }

    int sumBetween(DateTime from, DateTime toExclusive) => expenses
        .where((e) => !e.day.isBefore(from) && e.day.isBefore(toExclusive))
        .fold(0, (sum, e) => sum + e.piasters);

    SpendingForecastResult result({
      required ForecastStatus status,
      required int spent,
      int? projected,
      int? dailyRate,
      int daysRemaining = 0,
      int historyDays = 0,
    }) =>
        SpendingForecastResult(
          month: monthStart,
          asOf: asOf,
          status: status,
          spentInPiasters: spent,
          projectedInPiasters: projected,
          dailyRateInPiasters: dailyRate,
          daysInMonth: daysInMonth,
          daysRemaining: daysRemaining,
          historyDays: historyDays,
          budgetLimitInPiasters: limit,
          categoryId: categoryId,
        );

    // The month has not started.
    if (today.isBefore(monthStart)) {
      return result(
        status: ForecastStatus.upcoming,
        spent: 0,
        daysRemaining: daysInMonth,
      );
    }

    // The month is over: the actual total is final.
    if (!today.isBefore(nextMonth)) {
      final total = sumBetween(monthStart, nextMonth);
      return result(
        status: ForecastStatus.complete,
        spent: total,
        projected: total,
      );
    }

    // The month is in progress.
    final spent = sumBetween(monthStart, today.add(const Duration(days: 1)));
    final daysRemaining = daysInMonth - today.day;

    // Complete days in the window: [windowStart, today).
    var windowStart = DateTime(today.year, today.month, today.day - windowDays);
    if (firstDay != null && firstDay.isAfter(windowStart)) {
      windowStart = firstDay;
    }
    final historyDays = firstDay == null ? 0 : _daysBetween(windowStart, today);

    if (historyDays < minHistoryDays) {
      return result(
        status: ForecastStatus.insufficientData,
        spent: spent,
        daysRemaining: daysRemaining,
        historyDays: historyDays,
      );
    }

    final windowTotal = sumBetween(windowStart, today);
    final projected =
        spent + (windowTotal * daysRemaining / historyDays).round();

    return result(
      status: ForecastStatus.inProgress,
      spent: spent,
      projected: projected,
      dailyRate: (windowTotal / historyDays).round(),
      daysRemaining: daysRemaining,
      historyDays: historyDays,
    );
  }

  /// Most complete months averaged by [forNextMonth].
  static const int nextMonthHistoryMonths = 3;

  /// Fewest complete months needed by [forNextMonth].
  static const int nextMonthMinMonths = 2;

  /// Forecasts total expenses for the month after [asOf].
  ///
  /// Method: the average of the last [nextMonthHistoryMonths] complete
  /// calendar months before the current one. A month counts only if the
  /// user's records cover all of it: the month of the very first transaction
  /// counts only when that transaction is on the 1st. A covered month with no
  /// spending counts as zero. With fewer than [nextMonthMinMonths] months
  /// there is no projection. The current, unfinished month is not used.
  static NextMonthForecastResult forNextMonth({
    required Iterable<AppTransaction> transactions,
    required DateTime asOf,
    double? budgetLimit,
    String? categoryId,
  }) {
    final currentMonth = DateTime(asOf.year, asOf.month);
    final nextMonth = DateTime(asOf.year, asOf.month + 1);

    DateTime? firstDay;
    final totals = <DateTime, int>{};
    for (final transaction in transactions) {
      final date = transaction.occurredAt.toLocal();
      if (date.isAfter(asOf)) continue;

      final day = DateTime(date.year, date.month, date.day);
      if (firstDay == null || day.isBefore(firstDay)) firstDay = day;

      if (transaction.type != EntryType.expense) continue;
      if (categoryId != null && transaction.categoryId != categoryId) continue;
      final month = DateTime(date.year, date.month);
      totals[month] = (totals[month] ?? 0) + _toPiasters(transaction.amount);
    }

    final history = <MonthTotal>[];
    if (firstDay != null) {
      // First month fully covered by the user's records.
      final firstFullMonth = firstDay.day == 1
          ? DateTime(firstDay.year, firstDay.month)
          : DateTime(firstDay.year, firstDay.month + 1);

      for (var back = nextMonthHistoryMonths; back >= 1; back--) {
        final month = DateTime(currentMonth.year, currentMonth.month - back);
        if (month.isBefore(firstFullMonth)) continue;
        history.add(
          MonthTotal(month: month, amountInPiasters: totals[month] ?? 0),
        );
      }
    }

    final projected = history.length < nextMonthMinMonths
        ? null
        : (history.fold<int>(0, (sum, m) => sum + m.amountInPiasters) /
                history.length)
            .round();

    return NextMonthForecastResult(
      month: nextMonth,
      asOf: asOf,
      history: history,
      projectedInPiasters: projected,
      budgetLimitInPiasters:
          budgetLimit == null ? null : _toPiasters(budgetLimit),
      categoryId: categoryId,
    );
  }

  static int _toPiasters(double amount) => (amount * 100).round();

  /// Whole calendar days from [from] to [to], unaffected by daylight saving.
  static int _daysBetween(DateTime from, DateTime to) => DateTime.utc(
        to.year,
        to.month,
        to.day,
      ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
}

class _Expense {
  const _Expense(this.day, this.piasters);

  final DateTime day;
  final int piasters;
}
