import '../../../core/sync/synced_table.dart';
import '../../../core/utils/money.dart';
import '../../wallets/data/wallet_models.dart';
import 'transaction_models.dart';
import 'transaction_repository.dart';

/// Offline-first transactions (README section 6).
///
/// Every add / update / delete also changes the wallet balance, so the
/// wallet always equals opening balance + income − expenses ± transfers.
/// All checks run before anything is written, and the transaction and its
/// wallets are saved together in one all-or-nothing database transaction
/// ([SyncedTable.saveMany]), so a crash never leaves a balance out of step.
class LocalTransactionRepository implements TransactionRepository {
  LocalTransactionRepository({
    required SyncedTable transactions,
    required SyncedTable wallets,
  })  : _transactions = transactions,
        _wallets = wallets;

  final SyncedTable _transactions;
  final SyncedTable _wallets;

  static List<AppTransaction> _sorted(Iterable<AppTransaction> items) =>
      items.toList()..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));

  static List<AppTransaction> _parse(List<Map<String, dynamic>> rows) =>
      rows.map(AppTransaction.fromJson).toList();

  /// The wallet row with [delta] added to its balance. Throws
  /// [InsufficientFundsException] if that would go below zero.
  Future<Map<String, dynamic>> _walletAfter(String walletId, double delta) async {
    final row = await _wallets.get(walletId);
    if (row == null) throw StateError('Wallet not found');
    final wallet = Wallet.fromJson(row);
    final balance = roundMoney(wallet.balance + delta);
    if (balance < 0 && !wallet.allowNegative && delta < 0) {
      throw InsufficientFundsException(wallet.name);
    }
    return {...row, 'balance': balance};
  }

  void _validate(AppTransaction t) {
    if (t.amount <= 0) throw ArgumentError('Amount must be more than 0');
    if (t.walletId.isEmpty) throw ArgumentError('Choose a wallet');
  }   

  Map<String, dynamic> _json(AppTransaction t) =>
      {...t.toJson(), 'amount': roundMoney(t.amount)};

  @override 
  Future<AppTransaction> add(AppTransaction transaction) async {
    _validate(transaction);
    final wallet = await _walletAfter(transaction.walletId, transaction.signedAmount);
    final saved = await SyncedTable.saveMany([
      (_transactions, _json(transaction)),
      (_wallets, wallet),
    ]);
    return AppTransaction.fromJson(saved.first);
  }

  @override
  Future<void> update(AppTransaction transaction) async {
    _validate(transaction);
    final oldRow = await _transactions.get(transaction.id);
    if (oldRow == null) throw StateError('Transaction not found');
    final old = AppTransaction.fromJson(oldRow);

    final walletChanges = <Map<String, dynamic>>[];
    if (old.walletId == transaction.walletId) {
      final delta = transaction.signedAmount - old.signedAmount;
      if (delta != 0) walletChanges.add(await _walletAfter(transaction.walletId, delta));
    } else {  
      walletChanges
        ..add(await _walletAfter(old.walletId, -old.signedAmount))
        ..add(await _walletAfter(transaction.walletId, transaction.signedAmount));
    }

    await SyncedTable.saveMany([
      (_transactions, {...oldRow, ..._json(transaction)}),
      for (final w in walletChanges) (_wallets, w),
    ]);
  }

  @override
  Future<void> delete(String id) async {
    final row = await _transactions.get(id);
    if (row == null) return;
    final old = AppTransaction.fromJson(row);
    // Undo its effect: deleting an expense gives the money back.
    final wallet = await _walletAfter(old.walletId, -old.signedAmount);
    // Soft delete (synced as deleted_at), saved together with the wallet.
    await SyncedTable.saveMany([
      (_transactions, {...row, 'deleted_at': DateTime.now().toUtc().toIso8601String()}),
      (_wallets, wallet),
    ]);
  }

  @override
  Future<AppTransaction?> getById(String id) async {
    final row = await _transactions.get(id);
    return row == null ? null : AppTransaction.fromJson(row);
  }

  @override
  Future<List<AppTransaction>> list({TransactionFilter filter = const TransactionFilter()}) async =>
      _sorted(_parse(await _transactions.getAll()).where(filter.matches));

  @override
  Stream<List<AppTransaction>> watchAll() =>
      _transactions.watchAll().map((rows) => _sorted(_parse(rows)));

  @override
  Stream<List<AppTransaction>> watchByMonth(DateTime month) {
    final f = TransactionFilter(
      from: DateTime(month.year, month.month),
      to: DateTime(month.year, month.month + 1),
    );
    return _transactions.watchAll().map((rows) => _sorted(_parse(rows).where(f.matches)));
  }
}
