import 'package:fintrack/core/sync/in_memory_local_store.dart';
import 'package:fintrack/core/sync/remote_api.dart';
import 'package:fintrack/core/sync/sync_models.dart';
import 'package:fintrack/core/sync/sync_service.dart';
import 'package:fintrack/core/sync/synced_table.dart';
import 'package:fintrack/core/utils/uuid.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pretend Supabase: stamps server_updated_at and applies last-write-wins,
/// like migration 004 does.
class FakeRemote implements RemoteApi {
  bool online = true;
  final rejectIds = <String>{};
  final tables = <String, Map<String, Map<String, dynamic>>>{};
  int accepted = 0;
  int rejected = 0;
  int _tick = 0;

  String _stamp() =>
      DateTime.utc(2026, 1, 1).add(Duration(seconds: ++_tick)).toIso8601String();

  void serverEdit(String entity, Map<String, dynamic> row) =>
      tables.putIfAbsent(entity, () => {})[row['id'] as String] = {
        ...row,
        'server_updated_at': _stamp(),
      };

  @override
  Future<void> upsert(String entity, Map<String, dynamic> row) async {
    if (!online) throw const RemoteUnavailable('offline');
    if (rejectIds.contains(row['id'])) {
      rejected++;
      throw const RemoteRejected('invalid row');
    }
    accepted++;
    final table = tables.putIfAbsent(entity, () => {});
    final existing = table[row['id']];
    if (existing != null && rowUpdatedAt(row)!.isBefore(rowUpdatedAt(existing)!)) return;
    table[row['id'] as String] = {...row, 'server_updated_at': _stamp()};
  }

  @override
  Future<List<Map<String, dynamic>>> pullSince(String entity, String? since, {int limit = 500}) async {
    if (!online) throw const RemoteUnavailable('offline');
    final rows = (tables[entity]?.values.toList() ?? <Map<String, dynamic>>[])
        .where((r) => since == null || (r['server_updated_at'] as String).compareTo(since) > 0)
        .toList()
      ..sort((a, b) => (a['server_updated_at'] as String).compareTo(b['server_updated_at'] as String));
    return rows.take(limit).map(Map<String, dynamic>.of).toList();
  }
}

void main() {
  late DateTime now;
  late InMemoryLocalStore local;
  late FakeRemote remote;
  late SyncService sync;
  late SyncedTable wallets;

  setUp(() {
    now = DateTime.utc(2026, 12, 4, 10);
    local = InMemoryLocalStore(clock: () => now);
    remote = FakeRemote();
    sync = SyncService(local: local, remote: remote, entities: const ['wallets']);
    wallets = SyncedTable(
      entity: 'wallets',
      local: local,
      currentUserId: () => 'user-1',
      clock: () => now,
    );
  });

  tearDown(() => sync.dispose());

  Future<int> pending() async => (await local.pendingChanges(maxAttempts: 99)).length;

  test('a change made offline is uploaded once back online', () async {
    remote.online = false;
    final saved = await wallets.save({'name': 'Cash', 'type': 'cash', 'balance': 100});
    expect(saved['user_id'], 'user-1');
    expect(saved['id'], isNotEmpty);

    expect((await sync.syncNow()).state, SyncState.offline);
    expect(await pending(), 1);
    expect(await wallets.getAll(), hasLength(1)); // still usable offline

    remote.online = true;
    expect((await sync.syncNow()).state, SyncState.idle);
    expect(await pending(), 0);
    expect(remote.tables['wallets']![saved['id']]!['name'], 'Cash');
  });

  test('changes from another phone are downloaded', () async {
    remote.serverEdit('wallets', {
      'id': 'w-web',
      'user_id': 'user-1',
      'name': 'Added on another phone',
      'updated_at': '2026-12-04T09:00:00.000Z',
      'deleted_at': null,
    });
    await sync.syncNow();
    expect((await wallets.get('w-web'))!['name'], 'Added on another phone');
    expect(await local.cursor('wallets'), isNotNull);
  });

  test('an older copy from the server never overwrites a newer local edit', () async {
    await wallets.save({'id': 'w1', 'name': 'New name (10:00)'});
    await local.applyRemote('wallets', [
      {'id': 'w1', 'name': 'Old name (09:00)', 'updated_at': '2026-12-04T09:00:00.000Z'},
    ]);
    expect((await wallets.get('w1'))!['name'], 'New name (10:00)');
  });

  test('a late offline edit loses to a newer edit already on the server', () async {
    remote.online = false;
    await wallets.save({'id': 'w1', 'name': 'Edited offline at 10:00'});
    remote.serverEdit('wallets', {
      'id': 'w1',
      'user_id': 'user-1',
      'name': 'Edited on laptop at 11:00',
      'updated_at': '2026-12-04T11:00:00.000Z',
    });

    remote.online = true;
    await sync.syncNow();

    expect(remote.tables['wallets']!['w1']!['name'], 'Edited on laptop at 11:00');
    expect((await wallets.get('w1'))!['name'], 'Edited on laptop at 11:00');
  });

  test('two quick edits of the same row are uploaded once', () async {
    await wallets.save({'id': 'w1', 'name': 'First'});
    now = now.add(const Duration(seconds: 5));
    await wallets.save({'id': 'w1', 'name': 'Second'});
    expect(await pending(), 1);

    await sync.syncNow();
    expect(remote.accepted, 1);
    expect(remote.tables['wallets']!['w1']!['name'], 'Second');
  });

  test('a rejected change does not block the others and stops retrying', () async {
    remote.rejectIds.add('bad');
    await wallets.save({'id': 'bad', 'name': 'Broken'});
    await wallets.save({'id': 'good', 'name': 'Fine'});

    await sync.syncNow();
    expect(remote.tables['wallets']!.containsKey('good'), isTrue);
    expect(local.errors.values.single, 'invalid row');

    for (var i = 0; i < 10; i++) {
      await sync.syncNow();
    }
    expect(remote.rejected, sync.maxAttempts); // gave up after 5 tries
  });

  test('delete hides the row and syncs deleted_at', () async {
    await wallets.save({'id': 'w1', 'name': 'Old wallet'});
    await sync.syncNow();

    now = now.add(const Duration(minutes: 1));
    await wallets.delete('w1');
    expect(await wallets.getAll(), isEmpty);
    expect(await wallets.get('w1'), isNull);

    await sync.syncNow();
    expect(remote.tables['wallets']!['w1']!['deleted_at'], isNotNull);
  });

  test('saving while signed out is refused', () async {
    final signedOut = SyncedTable(entity: 'wallets', local: local, currentUserId: () => null);
    expect(() => signedOut.save({'name': 'x'}), throwsStateError);
  });

  test('uuidV4 has the right shape', () {
    expect(
      uuidV4(),
      matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')),
    );
  });
}
