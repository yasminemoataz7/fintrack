import '../../categories/data/category_models.dart';
import '../../transactions/data/transaction_models.dart';
import '../data/report_models.dart';

/// Converts raw transactions into calculated financial reports.
class AnalyticsService {
  const AnalyticsService();

  MonthlyReport buildMonthlyReport({
    required DateTime month,
    required Iterable<AppTransaction> transactions,
  }) {
    final monthStart = DateTime(month.year, month.month);
    final nextMonth = DateTime(month.year, month.month + 1);

    int totalIncome = 0;
    int totalExpenses = 0;

    int incomeCount = 0;
    int expenseCount = 0;

    final categoryTotals = <String?, int>{};
    final categoryCounts = <String?, int>{};
    final dailyTotals = <DateTime, int>{};

    // Process every transaction.
    for (final transaction in transactions) {
      final date = transaction.occurredAt.toLocal();

      // Ignore transactions outside the selected month.
      if (date.isBefore(monthStart) || !date.isBefore(nextMonth)) {
        continue;
      }

      // Convert Egyptian pounds to integer piasters.
      final amount = (transaction.amount * 100).round();

      if (transaction.type == EntryType.income) {
        totalIncome += amount;
        incomeCount++;
      } else if (transaction.type == EntryType.expense) {
        totalExpenses += amount;
        expenseCount++;

        // Group expenses by category.
        final categoryId = transaction.categoryId;

        categoryTotals[categoryId] = (categoryTotals[categoryId] ?? 0) + amount;

        categoryCounts[categoryId] = (categoryCounts[categoryId] ?? 0) + 1;

        // Group expenses by calendar day.
        final day = DateTime(date.year, date.month, date.day);

        dailyTotals[day] = (dailyTotals[day] ?? 0) + amount;
      }
    }

    // Create category spending models.
    final categorySpending = categoryTotals.entries
        .map(
          (entry) => CategorySpending(
            categoryId: entry.key,
            amountInPiasters: entry.value,
            transactionCount: categoryCounts[entry.key] ?? 0,
          ),
        )
        .toList();

    // Sort categories from highest to lowest spending.
    categorySpending.sort(
      (a, b) => b.amountInPiasters.compareTo(a.amountInPiasters),
    );

    // Create a daily spending model for every day of the month.
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;

    final dailySpending = List.generate(daysInMonth, (index) {
      final day = DateTime(month.year, month.month, index + 1);

      return DailySpending(
        date: day,
        amountInPiasters: dailyTotals[day] ?? 0,
      );
    });

    // Return the complete monthly report.
    return MonthlyReport(
      month: monthStart,
      totalIncomeInPiasters: totalIncome,
      totalExpensesInPiasters: totalExpenses,
      incomeCount: incomeCount,
      expenseCount: expenseCount,
      categorySpending: categorySpending,
      dailySpending: dailySpending,
    );
  }
}
