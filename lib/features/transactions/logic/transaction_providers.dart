import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/mock_transaction_repository.dart';
import '../data/transaction_models.dart';
import '../data/transaction_repository.dart';

/// TODO(M2): return SupabaseTransactionRepository when not using mocks
/// (and in week 4, M1's offline-first Drift version).
final transactionRepositoryProvider = Provider<TransactionRepository>(
  (ref) => MockTransactionRepository(),
);

/// Transactions for a month: ref.watch(monthTransactionsProvider(DateTime(2026, 12)))
final monthTransactionsProvider = StreamProvider.family<List<AppTransaction>, DateTime>(
  (ref, month) => ref.watch(transactionRepositoryProvider).watchByMonth(month),
);
