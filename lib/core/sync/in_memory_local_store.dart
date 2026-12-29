import 'dart:async';

import 'local_store.dart';
import 'sync_models.dart';
//LW MOCK DATAA




/// [LocalStore] kept in memory. Used in tests and in mock mode.
class InMemoryLocalStore implements LocalStore {
  InMemoryLocalStore({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final _rows = <String, Map<String, Map<String, dynamic>>>{};
  final _queue = <QueuedChange>[];
  final _errors = <int, String>{};
  final _cursors = <String, String>{};
  final _changes = StreamController<void>.broadcast();
  int _seq = 0;

  Map<String, Map<String, dynamic>> _table(String entity) =>
      _rows.putIfAbsent(entity, () => <String, Map<String, dynamic>>{});

  List<Map<String, dynamic>> _visible(String entity) => _table(entity)
      .values
      .where((r) => r['deleted_at'] == null)
      .map(Map<String, dynamic>.of)
      .toList();

  /// Last error per queued change (for debugging / tests).
  Map<int, String> get errors => Map.unmodifiable(_errors);

  @override
  Stream<List<Map<String, dynamic>>> watchRows(String entity) async* {
    yield _visible(entity);
    yield* _changes.stream.map((_) => _visible(entity));
  }

  @override
  Future<List<Map<String, dynamic>>> getRows(String entity, {bool includeDeleted = false}) async =>
      includeDeleted
          ? _table(entity).values.map(Map<String, dynamic>.of).toList()
          : _visible(entity);

  @override
  Future<Map<String, dynamic>?> getRow(String entity, String id) async {
    final r = _table(entity)[id];
    return r == null ? null : Map<String, dynamic>.of(r);
  }

  @override
  Future<void> writeLocal(String entity, Map<String, dynamic> row) async {
    await writeLocalMany([(entity: entity, row: row)]);
  }

  @override
  Future<List<QueuedChange>> pendingChanges({int limit = 500, int maxAttempts = 5}) async =>
      _queue.where((c) => c.attempts < maxAttempts).take(limit).toList();

  @override
  Stream<int> watchPendingCount() async* {
    yield _queue.length;
    yield* _changes.stream.map((_) => _queue.length);
  }

  @override
  Future<void> markPushed(int seq) async {
    _queue.removeWhere((c) => c.seq == seq);
    _errors.remove(seq);
    _changes.add(null);
  }

  @override
  Future<void> markFailed(int seq, String error) async {
    final i = _queue.indexWhere((c) => c.seq == seq);
    if (i == -1) return;
    final c = _queue[i];
    _queue[i] = QueuedChange(
      seq: c.seq,
      entity: c.entity,
      rowId: c.rowId,
      payload: c.payload,
      attempts: c.attempts + 1,
    );
    _errors[seq] = error;
  }

  @override
  Future<void> applyRemote(String entity, List<Map<String, dynamic>> rows) async {
    final table = _table(entity);
    for (final remote in rows) {
      final id = remote['id'] as String;
      final local = table[id];
      if (local != null) {
        final localAt = rowUpdatedAt(local);
        final remoteAt = rowUpdatedAt(remote);
        if (localAt != null && remoteAt != null && localAt.isAfter(remoteAt)) continue;
      }
      table[id] = Map<String, dynamic>.of(remote);
    }
    _changes.add(null);
  }

  @override
  Future<String?> cursor(String entity) async => _cursors[entity];

  @override
  Future<void> setCursor(String entity, String serverUpdatedAt) async =>
      _cursors[entity] = serverUpdatedAt;

  @override
  Future<void> clear() async {
    _rows.clear();
    _queue.clear();
    _errors.clear();
    _cursors.clear();
    _changes.add(null);
  }

  @override
  Future<void> close() => _changes.close();

  Map<String, dynamic> _stamp(Map<String, dynamic> row) =>
      Map<String, dynamic>.of(row)..['updated_at'] = _clock().toUtc().toIso8601String();

  @override
  Future<void> writeLocalMany(List<({String entity, Map<String, dynamic> row})> writes) async {
    // Prepare every row first. A bad row (such as a missing id) throws here,
    // before anything is changed, so nothing is saved or queued.
    final prepared = [
      for (final w in writes)
        (entity: w.entity, id: w.row['id'] as String, stamped: _stamp(w.row)),
    ];

    // Apply the prepared rows. This part cannot fail, so the batch is all-or-nothing.
    for (final p in prepared) {
      _table(p.entity)[p.id] = p.stamped;
      _queue.removeWhere((c) => c.entity == p.entity && c.rowId == p.id);
      _queue.add(QueuedChange(seq: ++_seq, entity: p.entity, rowId: p.id, payload: p.stamped));
    }
    _changes.add(null);
  }
}
