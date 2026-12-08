import 'package:fintrack/core/sync/in_memory_local_store.dart';
import 'package:fintrack/core/sync/synced_table.dart';
import 'package:fintrack/features/budgets/data/income_allocation_models.dart';
import 'package:fintrack/features/budgets/data/income_allocation_repository.dart';
import 'package:fintrack/features/budgets/data/local_income_allocation_repository.dart';
import 'package:fintrack/features/budgets/data/mock_income_allocation_repository.dart';
import 'package:flutter_test/flutter_test.dart';

IncomeAllocation decision(String txn, {String? category, String id = ''}) => IncomeAllocation(
      id: id,
      transactionId: txn,
      use: category == null ? IncomeUse.safeToSpend : IncomeUse.category,
      categoryId: category,
    );

/// The same behaviour is expected from the mock and the real repository.
void contractTests(String name, IncomeAllocationRepository Function() create) {
  group(name, () {
    late IncomeAllocationRepository repo;
    setUp(() => repo = create());

    test('add gives the decision an id', () async {
      final saved = await repo.addAllocation(decision('t-1', id: 'ignored'));
      expect(saved.id, isNotEmpty);
      expect(saved.id, isNot('ignored'));
      expect((await repo.getAllocations()).single.use, IncomeUse.safeToSpend);
    });

    test('one decision per income: a second add is refused', () async {
      await repo.addAllocation(decision('t-1'));
      expect(() => repo.addAllocation(decision('t-1', category: 'c-food')),
          throwsA(isA<DuplicateAllocationException>()));
      await repo.addAllocation(decision('t-2')); // another income is fine
      expect(await repo.getAllocations(), hasLength(2));
    });

    test('update changes the decision and keeps the id', () async {
      final saved = await repo.addAllocation(decision('t-1'));
      await repo.updateAllocation(decision('t-1', category: 'c-food', id: saved.id));
      final all = await repo.getAllocations();
      expect(all.single.id, saved.id);
      expect(all.single.use, IncomeUse.category);
      expect(all.single.categoryId, 'c-food');
    });

    test('update without an id is refused', () async {
      expect(() => repo.updateAllocation(decision('t-1')), throwsArgumentError);
    });

    test('watch emits after a change', () async {
      final counts = <int>[];
      final sub = repo.watchAllocations().listen((a) => counts.add(a.length));
      await pumpEventQueue();
      await repo.addAllocation(decision('t-1'));
      await pumpEventQueue();
      await sub.cancel();
      expect(counts.first, 0);
      expect(counts.last, 1);
    });
  });
}

void main() {
  contractTests('MockIncomeAllocationRepository', MockIncomeAllocationRepository.new);
  contractTests(
    'LocalIncomeAllocationRepository',
    () => LocalIncomeAllocationRepository(SyncedTable(
        entity: 'income_allocations', local: InMemoryLocalStore(), currentUserId: () => 'user-1')),
  );

  test('saves Supabase column names and queues the row for upload', () async {
    final store = InMemoryLocalStore();
    final repo = LocalIncomeAllocationRepository(
        SyncedTable(entity: 'income_allocations', local: store, currentUserId: () => 'user-1'));
    await repo.addAllocation(decision('t-1', category: 'c-food'));

    final row = (await store.getRows('income_allocations')).single;
    expect(row['user_id'], 'user-1');
    expect(row['transaction_id'], 't-1');
    expect(row['target'], 'category');
    expect(row['category_id'], 'c-food');
    expect((await store.pendingChanges()).single.entity, 'income_allocations');
  });

  test('safe-to-spend rows never carry a category', () {
    final json = const IncomeAllocation(
            id: 'x', transactionId: 't', use: IncomeUse.safeToSpend, categoryId: 'c-food')
        .toJson();
    expect(json['target'], 'safe_to_spend');
    expect(json['category_id'], isNull);
  });

  test('fromJson: category deleted on the server → asked again', () {
    final a = IncomeAllocation.fromJson(
        {'id': 'x', 'transaction_id': 't', 'target': 'category', 'category_id': null});
    expect(a.use, IncomeUse.category);
    expect(a.isUsable, isFalse);
  });
}
