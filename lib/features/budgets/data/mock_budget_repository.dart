import '../../../core/data/in_memory_table.dart';
import 'budget_models.dart';
import 'budget_repository.dart';

/// In-memory budgets for mock mode and tests. Seeds the current month with
/// budgets that match MockTransactionRepository's sample spending, so the
/// screen shows ok / warning / exceeded examples.
class MockBudgetRepository implements BudgetRepository {
  MockBudgetRepository({DateTime? now, bool seed = true}) {
    if (!seed) return;
    final month = monthOf(now ?? DateTime.now());
    Budget b(String id, String? categoryId, double limit) =>
        Budget(id: id, categoryId: categoryId, month: month, limitAmount: limit);
    for (final budget in [
      b('b-overall', null, 3000),
      b('b-food', 'c-food', 600),
      b('b-groceries', 'c-groceries', 350),
      b('b-transport', 'c-transport', 300),
      b('b-mobile', 'c-mobile', 120),
    ]) {
      _table.insert(budget);
    }
  }

  final _table = InMemoryTable<Budget>();

  List<Budget> _inMonth(Iterable<Budget> all, DateTime month) =>
      all.where((b) => b.month == monthOf(month)).toList();

  @override
  Stream<List<Budget>> watchBudgets(DateTime month) =>
      _table.watch().map((all) => _inMonth(all, month));

  @override
  Future<List<Budget>> getBudgets(DateTime month) async => _inMonth(_table.rows, month);

  @override
  Stream<Budget?> watchBudget(String id) =>
      _table.watch().map((all) => all.where((b) => b.id == id).firstOrNull);

  /// Store the month as day 1, like the database does.
  Budget _normalised(Budget b, String id) =>
      Budget(id: id, categoryId: b.categoryId, month: monthOf(b.month), limitAmount: b.limitAmount);

  @override
  Future<Budget> addBudget(Budget input) async {
    final budget = _normalised(input, mockId('b'));
    ensureNoDuplicateBudget(_inMonth(_table.rows, budget.month), budget);
    _table.insert(budget);
    return budget;
  }

  @override
  Future<Budget> updateBudget(Budget input) async {
    if (input.id.isEmpty) throw ArgumentError('updateBudget needs an id');
    final budget = _normalised(input, input.id);
    ensureNoDuplicateBudget(_inMonth(_table.rows, budget.month), budget);
    _table.replaceWhere((b) => b.id == budget.id, budget);
    return budget;
  }

  @override
  Future<void> deleteBudget(String id) async => _table.removeWhere((b) => b.id == id);
}
