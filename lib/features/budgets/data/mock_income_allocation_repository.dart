import '../../../core/data/in_memory_table.dart';
import 'income_allocation_models.dart';
import 'income_allocation_repository.dart';

/// In-memory decisions for mock mode and tests. Starts empty, so sample extra
/// income shows up as "not used yet".
class MockIncomeAllocationRepository implements IncomeAllocationRepository {
  final _table = InMemoryTable<IncomeAllocation>();

  @override
  Stream<List<IncomeAllocation>> watchAllocations() => _table.watch();

  @override
  Future<List<IncomeAllocation>> getAllocations() async => _table.rows;

  @override
  Future<IncomeAllocation> addAllocation(IncomeAllocation input) async {
    final a = input.withId(mockId('ia'));
    ensureOneAllocationPerIncome(_table.rows, a);
    _table.insert(a);
    return a;
  }

  @override
  Future<IncomeAllocation> updateAllocation(IncomeAllocation a) async {
    if (a.id.isEmpty) throw ArgumentError('updateAllocation needs an id');
    ensureOneAllocationPerIncome(_table.rows, a);
    _table.replaceWhere((x) => x.id == a.id, a);
    return a;
  }
}
