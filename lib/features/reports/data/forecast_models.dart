/// Where a forecast month stands relative to the `asOf` date.
enum ForecastStatus {
  /// The month has not started yet; nothing is projected.
  upcoming,

  /// The month is in progress and there is enough history to project.
  inProgress,

  /// The month is in progress but there is too little history to project.
  insufficientData,

  /// The month is over; the "projection" is simply the actual total.
  complete,
}

/// The result of `SpendingForecast.forMonth()`.
///
/// All money is held in integer piasters (100 piasters = 1 EGP), like
/// `MonthlyReport`. Double EGP getters are provided for display.
class SpendingForecastResult {
  const SpendingForecastResult({
    required this.month,
    required this.asOf,
    required this.status,
    required this.spentInPiasters,
    required this.daysInMonth,
    required this.daysRemaining,
    required this.historyDays,
    this.projectedInPiasters,
    this.dailyRateInPiasters,
    this.budgetLimitInPiasters,
    this.categoryId,
  });

  /// First day of the forecast month.
  final DateTime month;

  /// The moment the forecast was calculated for.
  final DateTime asOf;

  final ForecastStatus status;

  /// Expenses recorded in [month] up to and including [asOf].
  final int spentInPiasters;

  /// Estimated total spending for the whole month.
  /// Null when [status] is [ForecastStatus.upcoming] or
  /// [ForecastStatus.insufficientData].
  final int? projectedInPiasters;

  /// Average daily spending used for the projection (rounded for display).
  final int? dailyRateInPiasters;

  final int daysInMonth;

  /// Whole days left in the month after today.
  final int daysRemaining;

  /// Number of complete days of history the daily rate is based on.
  final int historyDays;

  /// The budget compared against; null when there is no budget.
  final int? budgetLimitInPiasters;

  /// The category forecast, or null for all spending.
  final String? categoryId;

  double get spent => spentInPiasters / 100;
  double? get projected =>
      projectedInPiasters == null ? null : projectedInPiasters! / 100;
  double? get dailyRate =>
      dailyRateInPiasters == null ? null : dailyRateInPiasters! / 100;
  double? get budgetLimit =>
      budgetLimitInPiasters == null ? null : budgetLimitInPiasters! / 100;

  /// Projected total minus budget: positive = expected overspend,
  /// negative = expected money left. Null without a budget or projection.
  int? get budgetDifferenceInPiasters {
    if (budgetLimitInPiasters == null || projectedInPiasters == null) {
      return null;
    }
    return projectedInPiasters! - budgetLimitInPiasters!;
  }

  double? get budgetDifference => budgetDifferenceInPiasters == null
      ? null
      : budgetDifferenceInPiasters! / 100;

  /// True when the projected (or final) total is above the budget.
  bool get isOverBudget => (budgetDifferenceInPiasters ?? 0) > 0;

  /// True when a month-end number is available to show.
  bool get hasProjection => projectedInPiasters != null;
}

/// One complete past month used as history for the next-month forecast.
class MonthTotal {
  const MonthTotal({required this.month, required this.amountInPiasters});

  /// First day of the month.
  final DateTime month;
  final int amountInPiasters;

  double get amount => amountInPiasters / 100;
}

/// The result of `SpendingForecast.forNextMonth()`: the expected total for
/// the month after `asOf`, based on previous complete months.
class NextMonthForecastResult {
  NextMonthForecastResult({
    required this.month,
    required this.asOf,
    required List<MonthTotal> history,
    this.projectedInPiasters,
    this.budgetLimitInPiasters,
    this.categoryId,
  }) : history = List.unmodifiable(history);

  /// First day of the month being forecast (the month after `asOf`).
  final DateTime month;
  final DateTime asOf;

  /// The complete months averaged, oldest first. Empty when none.
  final List<MonthTotal> history;

  /// Average of [history]; null when there are too few months.
  final int? projectedInPiasters;

  /// Next month's budget, if one is already set; null otherwise.
  final int? budgetLimitInPiasters;
  final String? categoryId;

  bool get hasProjection => projectedInPiasters != null;

  double? get projected =>
      projectedInPiasters == null ? null : projectedInPiasters! / 100;

  int? get budgetDifferenceInPiasters {
    if (budgetLimitInPiasters == null || projectedInPiasters == null) {
      return null;
    }
    return projectedInPiasters! - budgetLimitInPiasters!;
  }

  double? get budgetDifference => budgetDifferenceInPiasters == null
      ? null
      : budgetDifferenceInPiasters! / 100;

  bool get isOverBudget => (budgetDifferenceInPiasters ?? 0) > 0;
}
