import '../../../core/sync/synced_table.dart';
import 'income_allocation_models.dart';
import 'income_allocation_repository.dart';

/// The real repository: offline-first on `SyncedTable('income_allocations')`,
/// synced to Supabase `public.income_allocations` by M1's SyncService.
class LocalIncomeAllocationRepository implements IncomeAllocationRepository {
  LocalIncomeAllocationRepository(this._rows);

  final SyncedTable _rows;

  @override
  Stream<List<IncomeAllocation>> watchAllocations() =>
      _rows.watchAll().map((rows) => rows.map(IncomeAllocation.fromJson).toList());

  @override
  Future<List<IncomeAllocation>> getAllocations() async =>
      (await _rows.getAll()).map(IncomeAllocation.fromJson).toList();

  /// Empty id → SyncedTable generates a uuid.
  @override
  Future<IncomeAllocation> addAllocation(IncomeAllocation a) => _save(a.withId(''));

  @override
  Future<IncomeAllocation> updateAllocation(IncomeAllocation a) {
    if (a.id.isEmpty) throw ArgumentError('updateAllocation needs an id');
    return _save(a);
  }

  Future<IncomeAllocation> _save(IncomeAllocation a) async {
    ensureOneAllocationPerIncome(await getAllocations(), a);
    return IncomeAllocation.fromJson(await _rows.save(a.toJson()));
  }
}
