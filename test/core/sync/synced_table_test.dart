import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/core/sync/in_memory_local_store.dart';
import 'package:fintrack/core/sync/synced_table.dart';

void main() {
  late InMemoryLocalStore local;
  late SyncedTable wallets;
  late SyncedTable transactions;

  setUp(() {
    local = InMemoryLocalStore();
    wallets = SyncedTable(entity: 'wallets', local: local, currentUserId: () => 'u1');
    transactions = SyncedTable(entity: 'transactions', local: local, currentUserId: () => 'u1');
  });

  test('saveAll queues rows in the order given', () async {
    await wallets.saveAll([
      {'id': 'a', 'name': 'A'},
      {'id': 'b', 'name': 'B'},
    ]);

    final queued = await local.pendingChanges();
    expect(queued.map((q) => q.rowId), ['a', 'b']);
  });

  test('saveMany saves across tables in one batch, in order', () async {
    await SyncedTable.saveMany([
      (wallets, {'id': 'from', 'balance': 90}),
      (wallets, {'id': 'to', 'balance': 110}),
      (transactions, {'id': 't1', 'amount': 10}),
    ]);

    final queued = await local.pendingChanges();
    expect(queued.map((q) => '${q.entity}:${q.rowId}'),
        ['wallets:from', 'wallets:to', 'transactions:t1']);
  });

  test('saveAll adds ids and user_id when missing', () async {
    final saved = await wallets.saveAll([
      {'name': 'Cash'},
    ]);

    expect(saved.single['id'], isA<String>());
    expect(saved.single['user_id'], 'u1');
  });
}