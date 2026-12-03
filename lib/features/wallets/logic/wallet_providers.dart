import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/mock_wallet_repository.dart';
import '../data/wallet_models.dart';
import '../data/wallet_repository.dart';

/// TODO(M2): return SupabaseWalletRepository when not using mocks.
final walletRepositoryProvider = Provider<WalletRepository>(
  (ref) => MockWalletRepository(),
);

final walletsProvider = StreamProvider<List<Wallet>>(
  (ref) => ref.watch(walletRepositoryProvider).watchWallets(),
);
