import 'dart:convert';

import 'package:drift/drift.dart';

import '../local_store.dart';
import '../sync_models.dart';
import 'app_database.dart';

/// [LocalStore] backed by the phone's SQLite database (Drift).
class DriftLocalStore implements LocalStore {
  DriftLocalStore(this.db, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final AppDatabase db;
  final DateTime Function() _clock;

  static Map<String, dynamic> _decode(String json) =>
      Map<String, dynamic>.from(jsonDecode(json) as Map);

  LocalRowsCompanion _companion(String entity, Map<String, dynamic> row) =>
      LocalRowsCompanion.insert(
        entity: entity,
        id: row['id'] as String,
        payload: jsonEncode(row),
        updatedAt: Value(row['updated_at'] as String?),
        deleted: Value(row['deleted_at'] != null),
      );

  @override
  Stream<List<Map<String, dynamic>>> watchRows(String entity) =>
      (db.select(db.localRows)..where((r) => r.entity.equals(entity) & r.deleted.equals(false)))
          .watch()
          .map((rows) => rows.map((r) => _decode(r.payload)).toList());

  @override
  Future<List<Map<String, dynamic>>> getRows(String entity, {bool includeDeleted = false}) async {
    final query = db.select(db.localRows)..where((r) => r.entity.equals(entity));
    if (!includeDeleted) query.where((r) => r.deleted.equals(false));
    final rows = await query.get();
    return rows.map((r) => _decode(r.payload)).toList();
  }

  @override
  Future<Map<String, dynamic>?> getRow(String entity, String id) async {
    final row = await (db.select(db.localRows)
          ..where((r) => r.entity.equals(entity) & r.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : _decode(row.payload);
  }


  /// Saves one row and queues it. Must run inside a transaction.
  Future<void> _writeInside(String entity, Map<String, dynamic> row) async {
    final stamped = Map<String, dynamic>.of(row)
      ..['updated_at'] = _clock().toUtc().toIso8601String();
    final id = stamped['id'] as String;
    await db.into(db.localRows).insertOnConflictUpdate(_companion(entity, stamped));
    // Only the latest version of a row needs uploading.
    await (db.delete(db.syncQueue)
      ..where((q) => q.entity.equals(entity) & q.rowId.equals(id)))
        .go();
    await db.into(db.syncQueue).insert(
      SyncQueueCompanion.insert(
        entity: entity,
        rowId: id,
        payload: jsonEncode(stamped),
        createdAt: _clock(),
      ),
    );
  }

  @override
  Future<void> writeLocal(String entity, Map<String, dynamic> row) =>
      db.transaction(() => _writeInside(entity, row));

  @override
  Future<void> writeLocalMany(List<({String entity, Map<String, dynamic> row})> writes) =>
      db.transaction(() async {
        for (final write in writes) {
          await _writeInside(write.entity, write.row);
        }
      });

  @override
  Future<List<QueuedChange>> pendingChanges({int limit = 500, int maxAttempts = 5}) async {
    final rows = await (db.select(db.syncQueue)
          ..where((q) => q.attempts.isSmallerThanValue(maxAttempts))
          ..orderBy([(q) => OrderingTerm.asc(q.seq)])
          ..limit(limit))
        .get();
    return rows
        .map(
          (r) => QueuedChange(
            seq: r.seq,
            entity: r.entity,
            rowId: r.rowId,
            payload: _decode(r.payload),
            attempts: r.attempts,
          ),
        )
        .toList();
  }

  @override
  Stream<int> watchPendingCount() {
    final count = db.syncQueue.seq.count();
    return (db.selectOnly(db.syncQueue)..addColumns([count]))
        .watchSingle()
        .map((row) => row.read(count) ?? 0);
  }

  @override
  Future<void> markPushed(int seq) =>
      (db.delete(db.syncQueue)..where((q) => q.seq.equals(seq))).go();

  @override
  Future<void> markFailed(int seq, String error) => db.customUpdate(
        'UPDATE sync_queue SET attempts = attempts + 1, last_error = ? WHERE seq = ?',
        variables: [Variable.withString(error), Variable.withInt(seq)],
        updates: {db.syncQueue},
      );

  @override
  Future<void> applyRemote(String entity, List<Map<String, dynamic>> rows) =>
      db.transaction(() async {
        for (final remote in rows) {
          final local = await getRow(entity, remote['id'] as String);
          if (local != null) {
            final localAt = rowUpdatedAt(local);
            final remoteAt = rowUpdatedAt(remote);
            // Last-write-wins: keep the local copy if it is newer.
            if (localAt != null && remoteAt != null && localAt.isAfter(remoteAt)) continue;
          }
          await db.into(db.localRows).insertOnConflictUpdate(_companion(entity, remote));
        }
      });

  @override
  Future<String?> cursor(String entity) async {
    final row = await (db.select(db.syncCursors)..where((c) => c.entity.equals(entity)))
        .getSingleOrNull();
    return row?.serverUpdatedAt;
  }

  @override
  Future<void> setCursor(String entity, String serverUpdatedAt) => db
      .into(db.syncCursors)
      .insertOnConflictUpdate(
        SyncCursorsCompanion.insert(entity: entity, serverUpdatedAt: serverUpdatedAt),
      );

  @override
  Future<void> clear() => db.transaction(() async {
        await db.delete(db.localRows).go();
        await db.delete(db.syncQueue).go();
        await db.delete(db.syncCursors).go();
      });

  @override
  Future<void> close() => db.close();
}
