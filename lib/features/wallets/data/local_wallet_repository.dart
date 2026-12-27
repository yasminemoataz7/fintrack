import '../../../core/sync/synced_table.dart';
import '../../../core/utils/money.dart';
import 'wallet_models.dart';
import 'wallet_repository.dart';

/// Offline-first wallets (README section 6). Reads come from the phone;
/// writes are saved on the phone and uploaded by SyncService.
class LocalWalletRepository implements WalletRepository {
  LocalWalletRepository({
    required SyncedTable wallets,
    required SyncedTable transfers,
    required SyncedTable transactions,
  })  : _wallets = wallets,
        _transfers = transfers,
        _transactions = transactions;

  final SyncedTable _wallets;
  final SyncedTable _transfers;
  final SyncedTable _transactions;

  static List<Wallet> _toWallets(List<Map<String, dynamic>> rows) =>
      rows.map(Wallet.fromJson).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  @override
  Stream<List<Wallet>> watchWallets() => _wallets.watchAll().map(_toWallets);

  @override
  Future<List<Wallet>> getWallets() async => _toWallets(await _wallets.getAll());

  @override
  Stream<List<Transfer>> watchTransfers() =>
      _transfers.watchAll().map((rows) => rows.map(Transfer.fromJson).toList());

  @override
  Future<Wallet> addWallet({
    required String name,
    required WalletType type,
    double openingBalance = 0,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError('Wallet name is required');
    if (openingBalance < 0) throw ArgumentError('Opening balance cannot be negative');
    final saved = await _wallets.save({
      'name': trimmed,
      'type': type.name,
      'balance': roundMoney(openingBalance),
      'allow_negative': false,
    });
    return Wallet.fromJson(saved);
  }

  @override
  Future<void> updateWallet(Wallet wallet) async {
    if (wallet.name.trim().isEmpty) throw ArgumentError('Wallet name is required');
    if (!wallet.allowNegative && wallet.balance < 0) {
      throw InsufficientFundsException(wallet.name);
    }
    final existing = await _wallets.get(wallet.id);
    // Merge so columns the model doesn't know about (created_at…) are kept.
    await _wallets.save({...?existing, ...wallet.toJson(), 'balance': roundMoney(wallet.balance)});
  }

  @override
  Future<void> deleteWallet(String id) async {
    final rows = (await _transactions.getAll()).where((t) => t['wallet_id'] == id).toList();
    // Opening balance and correction rows are not history worth keeping the
    // wallet for; they are removed together with it.
    final usedByTransaction = rows.any((t) => t['is_adjustment'] != true);
    final usedByTransfer = (await _transfers.getAll())
        .any((t) => t['from_wallet_id'] == id || t['to_wallet_id'] == id);
    if (usedByTransaction || usedByTransfer) throw const WalletInUseException();
    for (final row in rows) {
      await _transactions.delete(row['id'] as String);
    }
    await _wallets.delete(id);
  }

  @override
  Future<void> transfer({
    required String fromWalletId,
    required String toWalletId,
    required double amount,
    String? note,
    DateTime? occurredAt,
  }) async {
    if (fromWalletId == toWalletId) {
      throw ArgumentError('Source and destination must be different');
    }
    if (amount <= 0) throw ArgumentError('Amount must be more than 0');

    final fromRow = await _wallets.get(fromWalletId);
    final toRow = await _wallets.get(toWalletId);
    if (fromRow == null || toRow == null) throw StateError('Wallet not found');
    final from = Wallet.fromJson(fromRow);
    final to = Wallet.fromJson(toRow);

    final value = roundMoney(amount);
    final fromBalance = roundMoney(from.balance - value);
    if (fromBalance < 0 && !from.allowNegative) throw InsufficientFundsException(from.name);

    // Check everything first, then write the three rows in one
    // all-or-nothing database transaction: money never leaves one wallet
    // without arriving in the other.
    final trimmedNote = note?.trim();
    await SyncedTable.saveMany([
      (
        _transfers,
        {
          'from_wallet_id': fromWalletId,
          'to_wallet_id': toWalletId,
          'amount': value,
          'note': (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
          'occurred_at': (occurredAt ?? DateTime.now()).toUtc().toIso8601String(),
        },
      ),
      (_wallets, {...fromRow, 'balance': fromBalance}),
      (_wallets, {...toRow, 'balance': roundMoney(to.balance + value)}),
    ]);
  }
}
