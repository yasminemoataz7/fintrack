import 'package:fintrack/core/sync/in_memory_local_store.dart';
import 'package:fintrack/core/sync/synced_table.dart';
import 'package:fintrack/features/budgets/data/budget_models.dart';
import 'package:fintrack/features/budgets/data/budget_repository.dart';
import 'package:fintrack/features/budgets/data/local_budget_repository.dart';
import 'package:fintrack/features/budgets/data/mock_budget_repository.dart';
import 'package:flutter_test/flutter_test.dart';

final dec = DateTime(2026, 12);
final nov = DateTime(2026, 11);

/// The same behaviour is expected from the mock and the real repository.
void contractTests(String name, BudgetRepository Function() create) {
  group(name, () {
    late BudgetRepository repo;
    setUp(() => repo = create());

    test('new budget gets an id and shows up in its month only', () async {
      final saved = await repo.addBudget(
          Budget(id: '', categoryId: 'c-food', month: DateTime(2026, 12, 17), limitAmount: 600));
      expect(saved.id, isNotEmpty);
      expect(saved.month, dec); // normalised to day 1
      expect((await repo.getBudgets(dec)).single.limitAmount, 600);
      expect(await repo.getBudgets(nov), isEmpty);
    });

    test('second budget for the same category + month is refused', () async {
      await repo.addBudget(Budget(id: '', categoryId: 'c-food', month: dec, limitAmount: 600));
      expect(
        () => repo.addBudget(Budget(id: '', categoryId: 'c-food', month: dec, limitAmount: 100)),
        throwsA(isA<DuplicateBudgetException>()),
      );
      // Same category in another month is fine; so is one overall budget.
      await repo.addBudget(Budget(id: '', categoryId: 'c-food', month: nov, limitAmount: 100));
      await repo.addBudget(Budget(id: '', month: dec, limitAmount: 3000));
      expect(
        () => repo.addBudget(Budget(id: '', month: dec, limitAmount: 1)),
        throwsA(isA<DuplicateBudgetException>()),
      );
    });

    test('editing keeps the id and updates the limit', () async {
      final saved =
          await repo.addBudget(Budget(id: '', categoryId: 'c-food', month: dec, limitAmount: 600));
      await repo.updateBudget(saved.copyWith(limitAmount: 750));
      final all = await repo.getBudgets(dec);
      expect(all.single.id, saved.id);
      expect(all.single.limitAmount, 750);
    });

    test('add always creates a new row, even if given an id', () async {
      final a = await repo.addBudget(
          Budget(id: 'x', categoryId: 'c-food', month: dec, limitAmount: 600));
      final b = await repo.addBudget(
          Budget(id: 'x', categoryId: 'c-transport', month: dec, limitAmount: 300));
      expect(a.id, isNot(b.id));
      expect(await repo.getBudgets(dec), hasLength(2));
    });

    test('update without an id is refused', () async {
      expect(
        () => repo.updateBudget(Budget(id: '', categoryId: 'c-food', month: dec, limitAmount: 1)),
        throwsArgumentError,
      );
    });

    test('update cannot move a budget onto a taken category', () async {
      await repo.addBudget(Budget(id: '', categoryId: 'c-food', month: dec, limitAmount: 600));
      final other =
          await repo.addBudget(Budget(id: '', categoryId: 'c-transport', month: dec, limitAmount: 300));
      expect(
        () => repo.updateBudget(Budget(
            id: other.id, categoryId: 'c-food', month: dec, limitAmount: 300)),
        throwsA(isA<DuplicateBudgetException>()),
      );
    });

    test('watchBudget emits the budget, its edits, then null once deleted', () async {
      final saved =
          await repo.addBudget(Budget(id: '', categoryId: 'c-food', month: dec, limitAmount: 600));
      final seen = <double?>[];
      final sub = repo.watchBudget(saved.id).listen((b) => seen.add(b?.limitAmount));
      await pumpEventQueue();
      await repo.updateBudget(saved.copyWith(limitAmount: 700));
      await pumpEventQueue();
      await repo.deleteBudget(saved.id);
      await pumpEventQueue();
      await sub.cancel();
      expect(seen.first, 600);
      expect(seen, contains(700));
      expect(seen.last, isNull);
      expect(await repo.watchBudget('missing').first, isNull);
    });

    test('delete removes it and watch emits the change', () async {
      final saved =
          await repo.addBudget(Budget(id: '', categoryId: 'c-food', month: dec, limitAmount: 600));
      final emissions = <int>[];
      final sub = repo.watchBudgets(dec).listen((b) => emissions.add(b.length));
      await pumpEventQueue();
      await repo.deleteBudget(saved.id);
      await pumpEventQueue();
      await sub.cancel();
      expect(emissions.first, 1);
      expect(emissions.last, 0);
      expect(await repo.getBudgets(dec), isEmpty);
    });
  });
}

void main() {
  contractTests('MockBudgetRepository', () => MockBudgetRepository(seed: false));

  late InMemoryLocalStore store;
  contractTests('LocalBudgetRepository', () {
    store = InMemoryLocalStore();
    return LocalBudgetRepository(
        SyncedTable(entity: 'budgets', local: store, currentUserId: () => 'user-1'));
  });

  group('LocalBudgetRepository ↔ Supabase row format', () {
    test('saves Supabase column names and queues the row for upload', () async {
      final store = InMemoryLocalStore();
      final repo = LocalBudgetRepository(
          SyncedTable(entity: 'budgets', local: store, currentUserId: () => 'user-1'));
      final saved = await repo.addBudget(
          Budget(id: '', categoryId: 'c-food', month: dec, limitAmount: 600.5));

      final row = (await store.getRows('budgets')).single;
      expect(row['id'], saved.id);
      expect(row['user_id'], 'user-1');
      expect(row['category_id'], 'c-food');
      expect(row['month'], '2026-12-01');
      expect(row['limit_amount'], 600.5);
      expect((await store.pendingChanges()).single.entity, 'budgets');
    });
  });

  test('Budget.fromJson reads numeric sent as text and a null category', () {
    final b = Budget.fromJson(
        {'id': 'x', 'category_id': null, 'month': '2026-12-01', 'limit_amount': '1250.75'});
    expect(b.isOverall, isTrue);
    expect(b.limitAmount, 1250.75);
    expect(b.month, dec);
  });

  test('mock seed matches the current month', () async {
    final repo = MockBudgetRepository(now: DateTime(2026, 12, 25));
    expect(await repo.getBudgets(dec), hasLength(5));
    expect(await repo.getBudgets(nov), isEmpty);
  });
}
