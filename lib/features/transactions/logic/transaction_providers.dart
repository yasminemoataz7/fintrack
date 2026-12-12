import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/sync/sync_providers.dart';
import '../../categories/data/category_models.dart';
import '../../categories/logic/category_providers.dart';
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

/// Category id → category (income and expense), for names and icons in lists.
final categoriesByIdProvider = Provider<Map<String, Category>>((ref) => {
      for (final type in EntryType.values)
        for (final c in ref.watch(pickableCategoriesProvider(type)).valueOrNull ?? const <Category>[])
          c.id: c,
    });

/// What the search screen is currently looking for. Resets when it closes.
final transactionFilterProvider =
    NotifierProvider.autoDispose<TransactionFilterNotifier, TransactionFilter>(
  TransactionFilterNotifier.new,
);

class TransactionFilterNotifier extends AutoDisposeNotifier<TransactionFilter> {
  @override
  TransactionFilter build() => const TransactionFilter();

  void setSearch(String text) => state = state.copyWith(search: () => text);

  void apply(TransactionFilter filter) => state = filter;

  /// Turns every filter off but keeps the search text.
  void clearFilters() => state = TransactionFilter(search: state.search);
}

final _allTransactionsProvider = StreamProvider.autoDispose<List<AppTransaction>>(
  (ref) => ref.watch(transactionRepositoryProvider).watchAll(),
);

/// Transactions matching [transactionFilterProvider], newest first. Filtered
/// in memory, so typing never reloads the list.
final filteredTransactionsProvider = Provider.autoDispose<AsyncValue<List<AppTransaction>>>((ref) {
  final filter = ref.watch(transactionFilterProvider);
  return ref
      .watch(_allTransactionsProvider)
      .whenData((items) => items.where(filter.matches).toList());
});
