import 'wallet_models.dart';

/// CONTRACT (M2 → everyone). Agree in week 1.
abstract class WalletRepository {
  Stream<List<Wallet>> watchWallets();
  Future<List<Wallet>> getWallets();
  Future<Wallet> addWallet({
    required String name,
    required WalletType type,
    double openingBalance = 0,
  });
  Future<void> updateWallet(Wallet wallet);
  Future<void> deleteWallet(String id);

  /// Every transfer, in no particular order; updates live.
  Stream<List<Transfer>> watchTransfers();

  /// Moves money between two wallets; both balances change together or not
  /// at all. Throws [ArgumentError] if from == to or amount <= 0.
  Future<void> transfer({
    required String fromWalletId,
    required String toWalletId,
    required double amount,
    String? note,
    DateTime? occurredAt,
  });
}
