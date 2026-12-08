/// Tables kept on the phone and synced with Supabase.
/// Group / split tables (M4) stay online-only because they are shared
/// between users.
const syncedEntities = <String>[
  'wallets',
  'categories',
  'transactions',
  'transfers',
  'recurring_rules',
  'budgets',
  'income_allocations', // extra-income decisions (M3, migration 007)
  'goals',
  'goal_contributions',
  'category_feedback', // auto-categorisation learning (M1)
  'category_models', // trained Naive Bayes model, download only (M1)
];

/// One change waiting in the sync queue.
class QueuedChange {
  const QueuedChange({
    required this.seq,
    required this.entity,
    required this.rowId,
    required this.payload,
    this.attempts = 0,
  });

  /// Order of the change: older changes are uploaded first.
  final int seq;
  final String entity;
  final String rowId;

  /// The full row as JSON (including updated_at / deleted_at).
  final Map<String, dynamic> payload;
  final int attempts;
}

enum SyncState { idle, syncing, offline, error }

class SyncStatus {
  const SyncStatus({required this.state, this.lastSyncedAt, this.message});

  static const initial = SyncStatus(state: SyncState.idle);

  final SyncState state;
  final DateTime? lastSyncedAt;
  final String? message;

  SyncStatus copyWith({SyncState? state, DateTime? lastSyncedAt, String? message}) =>
      SyncStatus(
        state: state ?? this.state,
        lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
        message: message,
      );
}

/// No internet / server unreachable / session expired: try again later.
class RemoteUnavailable implements Exception {
  const RemoteUnavailable(this.message);
  final String message;
  @override
  String toString() => 'RemoteUnavailable: $message';
}

/// The server refused this row (e.g. invalid data). Retrying won't help much.
class RemoteRejected implements Exception {
  const RemoteRejected(this.message);
  final String message;
  @override
  String toString() => 'RemoteRejected: $message';
}

/// Reads a row's `updated_at` (ISO string) as UTC; null if missing.
DateTime? rowUpdatedAt(Map<String, dynamic> row) {
  final v = row['updated_at'];
  return v is String ? DateTime.tryParse(v)?.toUtc() : null;
}
