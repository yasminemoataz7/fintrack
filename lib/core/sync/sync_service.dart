import 'dart:async';

import 'local_store.dart';
import 'remote_api.dart';
import 'sync_models.dart';

/// CONTRACT (M1 → everyone): keeps the phone's database and Supabase in sync.
///
/// 1. Push: uploads queued local changes, oldest first.
/// 2. Pull: downloads rows changed on the server since the last sync.
///
/// Runs on a timer, when the app comes back to the foreground, and shortly
/// after any local change. If the phone is offline it simply tries again
/// later; nothing is lost because changes stay in the queue.
class SyncService {
  SyncService({
    required this.local,
    required this.remote,
    this.entities = syncedEntities,
    this.interval = const Duration(seconds: 30),
    this.maxAttempts = 5,
    this.pageSize = 500,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final LocalStore local;
  final RemoteApi remote;
  final List<String> entities;
  final Duration interval;

  /// A change the server rejects this many times is skipped so it can't
  /// block the rest of the queue (it stays in the queue for debugging).
  final int maxAttempts;
  final int pageSize;
  final DateTime Function() _clock;

  final _statusController = StreamController<SyncStatus>.broadcast();
  SyncStatus _status = SyncStatus.initial;
  Timer? _timer;
  Timer? _debounce;
  Future<SyncStatus>? _running;

  SyncStatus get status => _status;

  Stream<SyncStatus> watchStatus() async* {
    yield _status;
    yield* _statusController.stream;
  }

  /// Starts automatic syncing (call after sign-in).
  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) => syncNow());
    syncNow();
  }

  /// Stops automatic syncing (call on sign-out).
  void stop() {
    _timer?.cancel();
    _timer = null;
    _debounce?.cancel();
    _debounce = null;
  }

  /// Sync a couple of seconds after the last local change (batches quick edits).
  void scheduleSoon() {
    if (_timer == null) return; // not signed in / not started
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), syncNow);
  }

  /// Push then pull. If a sync is already running, waits for it instead of
  /// starting a second one.
  Future<SyncStatus> syncNow() => _running ??= _run().whenComplete(() => _running = null);

  Future<SyncStatus> _run() async {
    _emit(_status.copyWith(state: SyncState.syncing));
    try {
      await _push();
      await _pull();
      _emit(SyncStatus(state: SyncState.idle, lastSyncedAt: _clock()));
    } on RemoteUnavailable catch (e) {
      _emit(_status.copyWith(state: SyncState.offline, message: e.message));
    } catch (e) {
      _emit(_status.copyWith(state: SyncState.error, message: e.toString()));
    }
    return _status;
  }

  Future<void> _push() async {
    final changes = await local.pendingChanges(maxAttempts: maxAttempts);
    for (final change in changes) {
      try {
        await remote.upsert(change.entity, change.payload);
        await local.markPushed(change.seq);
      } on RemoteRejected catch (e) {
        await local.markFailed(change.seq, e.message);
      }
      // RemoteUnavailable is not caught: stop pushing and keep the order.
    }
  }

  Future<void> _pull() async {
    for (final entity in entities) {
      while (true) {
        final since = await local.cursor(entity);
        final rows = await remote.pullSince(entity, since, limit: pageSize);
        if (rows.isEmpty) break;
        await local.applyRemote(entity, rows);
        final newest = rows.last['server_updated_at'];
        if (newest is String) await local.setCursor(entity, newest);
        if (rows.length < pageSize || newest is! String) break;
      }
    }
  }

  void _emit(SyncStatus s) {
    _status = s;
    if (!_statusController.isClosed) _statusController.add(s);
  }

  void dispose() {
    stop();
    _statusController.close();
  }
}
