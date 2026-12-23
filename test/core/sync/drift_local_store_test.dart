import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/core/sync/drift/app_database.dart';
import 'package:fintrack/core/sync/drift/drift_local_store.dart';

void main() {
  late DriftLocalStore store;

  setUp(() {
    store = DriftLocalStore(AppDatabase(NativeDatabase.memory()));
  });

  tearDown(() => store.close());

  test('writeLocalMany saves nothing if one write fails', () async {
    await expectLater(
      store.writeLocalMany([
        (entity: 'wallets', row: {'id': 'w1', 'name': 'Cash'}),
        (entity: 'wallets', row: {'name': 'no id'}), // throws: id is required
      ]),
      throwsA(isA<TypeError>()),
    );

    expect(await store.getRow('wallets', 'w1'), isNull);
    expect(await store.pendingChanges(), isEmpty);
  });

  test('writeLocalMany queues changes in the order given', () async {
    await store.writeLocalMany([
      (entity: 'wallets', row: {'id': 'a', 'name': 'A'}),
      (entity: 'transactions', row: {'id': 'b', 'amount': 5}),
      (entity: 'wallets', row: {'id': 'c', 'name': 'C'}),
    ]);

    final queued = await store.pendingChanges();
    expect(queued.map((q) => q.rowId), ['a', 'b', 'c']);
  });
}