/// Represents the total spending in one expense category.
class CategorySpending {
  const CategorySpending({
    required this.categoryId,
    required this.amountInPiasters,
    required this.transactionCount,
  });

  final String? categoryId;
  final int amountInPiasters;
  final int transactionCount;

  /// Converts piasters to Egyptian pounds.
  double get amount => amountInPiasters / 100;

  /// Calculates the category's percentage of total expenses.
  double percentageOf(int totalExpensesInPiasters) {
    if (totalExpensesInPiasters <= 0) return 0;

    return (amountInPiasters / totalExpensesInPiasters) * 100;
  }
}

/// Represents the total expenses recorded on one calendar day.
class DailySpending {
  const DailySpending({
    required this.date,
    required this.amountInPiasters,
  });

  final DateTime date;
  final int amountInPiasters;

  double get amount => amountInPiasters / 100;
}

/// Contains the calculated financial statistics for one month.
class MonthlyReport {
  MonthlyReport({
    required this.month,
    required this.totalIncomeInPiasters,
    required this.totalExpensesInPiasters,
    required this.incomeCount,
    required this.expenseCount,
    required List<CategorySpending> categorySpending,
    required List<DailySpending> dailySpending,
  })  : categorySpending = List.unmodifiable(categorySpending),
        dailySpending = List.unmodifiable(dailySpending);

  final DateTime month;

  final int totalIncomeInPiasters;
  final int totalExpensesInPiasters;

  final int incomeCount;
  final int expenseCount;

  final List<CategorySpending> categorySpending;
  final List<DailySpending> dailySpending;

  /// Total income in Egyptian pounds.
  double get totalIncome => totalIncomeInPiasters / 100;

  /// Total expenses in Egyptian pounds.
  double get totalExpenses => totalExpensesInPiasters / 100;

  /// Income minus expenses, stored precisely in piasters.
  int get netIncomeInPiasters =>
      totalIncomeInPiasters - totalExpensesInPiasters;

  double get netIncome => netIncomeInPiasters / 100;

  /// Total number of income and expense transactions.
  int get transactionCount => incomeCount + expenseCount;

  /// Percentage of income remaining after expenses.
  /// Null when no income has been recorded.
  double? get savingsRate {
    if (totalIncomeInPiasters <= 0) return null;

    return (netIncomeInPiasters / totalIncomeInPiasters) * 100;
  }

  /// Average amount spent per expense transaction.
  double get averageExpense {
    if (expenseCount == 0) return 0;

    return totalExpenses / expenseCount;
  }

  /// Returns the category with the highest spending.
  CategorySpending? get topCategory {
    if (categorySpending.isEmpty) return null;

    return categorySpending.reduce(
      (a, b) => a.amountInPiasters >= b.amountInPiasters ? a : b,
    );
  }

  /// Indicates whether the selected month has no transactions.
  bool get isEmpty => transactionCount == 0;
}
