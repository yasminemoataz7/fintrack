import '../../../core/data/in_memory_table.dart';
import 'wallet_models.dart';
import 'wallet_repository.dart';

class MockWalletRepository implements WalletRepository {
  final _table = InMemoryTable<Wallet>([
    const Wallet(id: 'w-cash', name: 'Cash', type: WalletType.cash, balance: 850),
    const Wallet(id: 'w-bank', name: 'CIB Card', type: WalletType.bank, balance: 2400),
    const Wallet(id: 'w-voda', name: 'Vodafone Cash', type: WalletType.mobile, balance: 300),
  ]);

  @override
  Stream<List<Wallet>> watchWallets() => _table.watch();

  @override
  Future<List<Wallet>> getWallets() async => _table.rows;

  @override
  Future<Wallet> addWallet({
    required String name,
    required WalletType type,
    double openingBalance = 0,
  }) async {
    final w = Wallet(id: mockId('w'), name: name, type: type, balance: openingBalance);
    _table.insert(w);
    return w;
  }

  @override
  Future<void> updateWallet(Wallet wallet) async =>
      _table.replaceWhere((w) => w.id == wallet.id, wallet);

  @override
  Future<void> deleteWallet(String id) async => _table.removeWhere((w) => w.id == id);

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
    final from = _table.rows.firstWhere((w) => w.id == fromWalletId);
    final to = _table.rows.firstWhere((w) => w.id == toWalletId);
    if (!from.allowNegative && from.balance < amount) {
      throw ArgumentError('Not enough money in ${from.name}');
    }
    _table.replaceWhere((w) => w.id == from.id, from.copyWith(balance: from.balance - amount));
    _table.replaceWhere((w) => w.id == to.id, to.copyWith(balance: to.balance + amount));
  }
}
