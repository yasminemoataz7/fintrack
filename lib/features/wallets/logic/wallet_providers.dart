import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/sync/sync_providers.dart';
import '../data/local_wallet_repository.dart';
import '../data/mock_wallet_repository.dart';
import '../data/wallet_models.dart';
import '../data/wallet_repository.dart';

/// Mock data in mock mode, otherwise offline-first (Drift + sync).
final walletRepositoryProvider = Provider<WalletRepository>((ref) {
  if (ref.watch(useMocksProvider)) return MockWalletRepository();
  return LocalWalletRepository(
    wallets: ref.watch(syncedTableProvider('wallets')),
    transfers: ref.watch(syncedTableProvider('transfers')),
    transactions: ref.watch(syncedTableProvider('transactions')),
  );
});

final walletsProvider = StreamProvider<List<Wallet>>(
  (ref) => ref.watch(walletRepositoryProvider).watchWallets(),
);

final transfersProvider = StreamProvider<List<Transfer>>(
  (ref) => ref.watch(walletRepositoryProvider).watchTransfers(),
);

/// Sum of all wallet balances, for the Home summary card.
final totalBalanceProvider = Provider<AsyncValue<double>>(
  (ref) => ref
      .watch(walletsProvider)
      .whenData((ws) => ws.fold<double>(0, (sum, w) => sum + w.balance)),
);
