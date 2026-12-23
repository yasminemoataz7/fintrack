import '../utils/uuid.dart';
import 'local_store.dart';

/// What module repositories use to read and write offline-first data.
///
/// Example (M2's wallet repository):
/// ```dart
/// class LocalWalletRepository implements WalletRepository {
///   LocalWalletRepository(this._wallets);
///   final SyncedTable _wallets;   // ref.watch(syncedTableProvider('wallets'))
///
///   @override
///   Stream<List<Wallet>> watchWallets() =>
///       _wallets.watchAll().map((rows) => rows.map(Wallet.fromJson).toList());
///
///   @override
///   Future<void> updateWallet(Wallet w) => _wallets.save(w.toJson());
///
///   @override
///   Future<void> deleteWallet(String id) => _wallets.delete(id);
/// }
/// ```
/// Reads come from the phone instantly; writes are saved on the phone and
/// uploaded by the SyncService when there is internet.
class SyncedTable {
  SyncedTable({
    required this.entity,
    required LocalStore local,
    required String? Function() currentUserId,
    void Function()? onChanged,
    DateTime Function()? clock,
  })  : _local = local,
        _currentUserId = currentUserId,
        _onChanged = onChanged,
        _clock = clock ?? DateTime.now;

  /// Supabase table name, e.g. 'transactions'.
  final String entity;
  final LocalStore _local;
  final String? Function() _currentUserId;
  final void Function()? _onChanged;
  final DateTime Function() _clock;

  /// All non-deleted rows; updates live.
  Stream<List<Map<String, dynamic>>> watchAll() => _local.watchRows(entity);

  Future<List<Map<String, dynamic>>> getAll() => _local.getRows(entity);

  Future<Map<String, dynamic>?> get(String id) async {
    final row = await _local.getRow(entity, id);
    return row == null || row['deleted_at'] != null ? null : row;
  }

  /// Adds `id` (new UUID) and `user_id` if missing, and removes server-only fields.
  Map<String, dynamic> _prepare(Map<String, dynamic> row) {
    final userId = _currentUserId();
    if (userId == null) throw StateError('Not signed in');
    final r = Map<String, dynamic>.of(row)..remove('server_updated_at');
    final id = r['id'];
    if (id is! String || id.isEmpty) r['id'] = uuidV4();
    r['user_id'] ??= userId;
    return r;
  }

  /// Insert or update. Returns the saved row.
  Future<Map<String, dynamic>> save(Map<String, dynamic> row) async {
    final r = _prepare(row);
    await _local.writeLocal(entity, r);
    _onChanged?.call();
    return r;
  }

  /// Saves several rows of this table in one all-or-nothing transaction.
  /// The sync queue keeps the order of [rows].
  Future<List<Map<String, dynamic>>> saveAll(List<Map<String, dynamic>> rows) =>
      saveMany([for (final row in rows) (this, row)]);

  /// Saves rows across one or more tables in one all-or-nothing transaction.
  /// Use this for changes that touch several tables, such as a transfer
  /// (two wallets plus a transaction). All tables must share one [LocalStore].
  /// Returns the saved rows in the same order as [writes].
  static Future<List<Map<String, dynamic>>> saveMany(
      List<(SyncedTable, Map<String, dynamic>)> writes,
      ) async {
    if (writes.isEmpty) return const [];
    final prepared = [for (final (table, row) in writes) table._prepare(row)];
    await writes.first.$1._local.writeLocalMany([
      for (var i = 0; i < writes.length; i++) (entity: writes[i].$1.entity, row: prepared[i]),
    ]);
    for (final table in writes.map((w) => w.$1).toSet()) {
      table._onChanged?.call();
    }
    return prepared;
  }

  /// Soft delete: the row is hidden everywhere and the deletion is synced.
  Future<void> delete(String id) async {
    final row = await _local.getRow(entity, id);
    if (row == null || row['deleted_at'] != null) return;
    row['deleted_at'] = _clock().toUtc().toIso8601String();
    await _local.writeLocal(entity, row);
    _onChanged?.call();
  }
}