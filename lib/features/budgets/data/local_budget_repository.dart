import '../../../core/sync/synced_table.dart';
import 'budget_models.dart';
import 'budget_repository.dart';

/// The real repository: offline-first. Rows live in the phone's database
/// and M1's SyncService uploads them to Supabase `public.budgets`.
/// Use with `ref.watch(syncedTableProvider('budgets'))`.
class LocalBudgetRepository implements BudgetRepository {
  LocalBudgetRepository(this._budgets);

  final SyncedTable _budgets;

  List<Budget> _inMonth(List<Map<String, dynamic>> rows, DateTime month) => rows
      .map(Budget.fromJson)
      .where((b) => b.month == monthOf(month))
      .toList();

  @override
  Stream<List<Budget>> watchBudgets(DateTime month) =>
      _budgets.watchAll().map((rows) => _inMonth(rows, month));

  @override
  Future<List<Budget>> getBudgets(DateTime month) async =>
      _inMonth(await _budgets.getAll(), month);

  @override
  Stream<Budget?> watchBudget(String id) => _budgets.watchAll().map((rows) => rows
      .where((r) => r['id'] == id && r['deleted_at'] == null)
      .map(Budget.fromJson)
      .firstOrNull);

  /// Empty id → SyncedTable generates a uuid.
  @override
  Future<Budget> addBudget(Budget budget) => _save(budget.copyWith(id: ''));

  @override
  Future<Budget> updateBudget(Budget budget) {
    if (budget.id.isEmpty) throw ArgumentError('updateBudget needs an id');
    return _save(budget);
  }

  /// SyncedTable.save() is an upsert, so add and update share it.
  Future<Budget> _save(Budget budget) async {
    ensureNoDuplicateBudget(await getBudgets(budget.month), budget);
    final saved = await _budgets.save(budget.toJson());
    return Budget.fromJson(saved);
  }

  @override
  Future<void> deleteBudget(String id) => _budgets.delete(id);
}
