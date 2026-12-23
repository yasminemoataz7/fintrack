import 'sync_models.dart';

/// The phone's local database, as the sync engine sees it.
/// Implemented with Drift ([DriftLocalStore]) in the app and in memory
/// ([InMemoryLocalStore]) in tests and mock mode.
///
/// Rows are stored as JSON maps using the same column names as Supabase.
abstract class LocalStore {
  /// Non-deleted rows of [entity]; emits again after every change.
  Stream<List<Map<String, dynamic>>> watchRows(String entity);

  Future<List<Map<String, dynamic>>> getRows(String entity, {bool includeDeleted = false});

  Future<Map<String, dynamic>?> getRow(String entity, String id);

  /// Saves a row made on this phone AND queues it for upload, in one
  /// transaction. Stamps `updated_at` with the current time. Any older
  /// queued change for the same row is replaced (only the latest matters).
  Future<void> writeLocal(String entity, Map<String, dynamic> row);
  Future<void> writeLocalMany(List<({String entity, Map<String, dynamic> row})> writes);
  /// Queued changes in the order they were made, skipping changes that
  /// already failed [maxAttempts] times.
  Future<List<QueuedChange>> pendingChanges({int limit = 500, int maxAttempts = 5});

  Stream<int> watchPendingCount();

  Future<void> markPushed(int seq);

  Future<void> markFailed(int seq, String error);

  /// Merges rows downloaded from Supabase. Last-write-wins: a row is only
  /// overwritten if the downloaded copy is at least as new as the local one.
  Future<void> applyRemote(String entity, List<Map<String, dynamic>> rows);

  /// `server_updated_at` of the newest row already downloaded for [entity].
  Future<String?> cursor(String entity);

  Future<void> setCursor(String entity, String serverUpdatedAt);

  /// Deletes everything (used on sign-out).
  Future<void> clear();

  Future<void> close();
}
