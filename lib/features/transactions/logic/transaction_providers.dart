import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/sync/sync_providers.dart';
import '../../wallets/data/mock_wallet_repository.dart';
import '../../wallets/logic/wallet_providers.dart';
import '../data/local_transaction_repository.dart';
import '../data/mock_transaction_repository.dart';
import '../data/transaction_models.dart';
import '../data/transaction_repository.dart';

/// Mock data in mock mode, otherwise offline-first (Drift + sync).
/// Adding, editing or deleting a transaction also updates its wallet balance.
final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  if (ref.watch(useMocksProvider)) {
    final wallets = ref.watch(walletRepositoryProvider);
    return MockTransactionRepository(
      wallets: wallets is MockWalletRepository ? wallets : null,
    );
  }
  return LocalTransactionRepository(
    transactions: ref.watch(syncedTableProvider('transactions')),
    wallets: ref.watch(syncedTableProvider('wallets')),
  );
});

/// Transactions for a month: ref.watch(monthTransactionsProvider(DateTime(2026, 12)))
final monthTransactionsProvider = StreamProvider.family<List<AppTransaction>, DateTime>(
  (ref, month) => ref.watch(transactionRepositoryProvider).watchByMonth(month),
);
