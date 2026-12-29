
const syncedEntities = <String>[
  'wallets',             //asm tables kolha ashan nshof anhe tables btsync
  'categories',
  'transactions',
  'transfers',
  'recurring_rules',
  'budgets',
  'income_allocations', // extra-income decisions (M3, migration 007)
  'goals',
  'goal_contributions',

];

// One change waiting in the sync queue.
class QueuedChange {
  const QueuedChange({
    required this.seq,
    required this.entity,
    required this.rowId,
    required this.payload,
    this.attempts = 0,
  });
  final int seq; // Order of the change: older changes are uploaded first.
  final String entity;// which table
  final String rowId;
  final Map<String, dynamic> payload; // The full row as JSON (including updated_at / deleted_at).
  final int attempts;// how many times it failed
}

enum SyncState { idle, syncing, offline, error }

class SyncStatus { //bt hold state we m3aha extra details
  const SyncStatus({required this.state, this.lastSyncedAt, this.message});

  static const initial = SyncStatus(state: SyncState.idle);//ready made initial value

  final SyncState state;
  final DateTime? lastSyncedAt;  // when it last finished OK (null = never)
  final String? message;  //the error text

  SyncStatus copyWith({SyncState? state, DateTime? lastSyncedAt, String? message}) =>
      SyncStatus( //copy the state and only change what you pass here
        state: state ?? this.state,
        lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
        message: message,
      );
}

// No internet / server unreachable / session expired: try again later.
class RemoteUnavailable implements Exception {
  const RemoteUnavailable(this.message);
  final String message;
  @override
  String toString() => 'RemoteUnavailable: $message';
}

// The server refused this row (e.g. invalid data). Retrying won't help much.
class RemoteRejected implements Exception {
  const RemoteRejected(this.message);
  final String message;
  @override
  String toString() => 'RemoteRejected: $message';
}

// Reads a row's `updated_at` (ISO string) as UTC; null if missing.
DateTime? rowUpdatedAt(Map<String, dynamic> row) {
  final v = row['updated_at']; //hakhod updated at value mn row
  return v is String ? DateTime.tryParse(v)?.toUtc() : null; //lw heya b string hhwlha le time format
}
