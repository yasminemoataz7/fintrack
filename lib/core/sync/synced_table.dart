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

  /// Insert or update. Adds `id` (new UUID) and `user_id` if missing.
  /// Returns the saved row.
  Future<Map<String, dynamic>> save(Map<String, dynamic> row) async {
    final userId = _currentUserId();
    if (userId == null) throw StateError('Not signed in');
    final r = Map<String, dynamic>.of(row)..remove('server_updated_at');
    final id = r['id'];
    if (id is! String || id.isEmpty) r['id'] = uuidV4();
    r['user_id'] ??= userId;
    await _local.writeLocal(entity, r);
    _onChanged?.call();
    return r;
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
