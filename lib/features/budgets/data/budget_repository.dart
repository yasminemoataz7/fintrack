import 'budget_models.dart';

/// CONTRACT (M3; M5 reports may read budgets later).
/// Don't change method names without telling the team.
abstract class BudgetRepository {
  /// Budgets (overall + per category) of the calendar month of [month];
  /// emits again whenever something changes.
  Stream<List<Budget>> watchBudgets(DateTime month);

  Future<List<Budget>> getBudgets(DateTime month);

  /// One budget (detail screen); emits null once it is deleted.
  Stream<Budget?> watchBudget(String id);

  /// Insert a new budget; the repository gives it an id. Returns it.
  /// Throws [DuplicateBudgetException] if a budget already exists for the
  /// same category and month.
  Future<Budget> addBudget(Budget budget);

  /// Update an existing budget (same id). Same duplicate check as [addBudget].
  Future<Budget> updateBudget(Budget budget);

  /// Soft delete (synced as deleted_at).
  Future<void> deleteBudget(String id);
}

/// Shared by every implementation so the rule lives in one place.
void ensureNoDuplicateBudget(Iterable<Budget> sameMonth, Budget budget) {
  final clash = sameMonth.any((b) => b.categoryId == budget.categoryId && b.id != budget.id);
  if (clash) throw DuplicateBudgetException(budget.categoryId, budget.month);
}
