import 'package:fintrack/core/sync/in_memory_local_store.dart';
import 'package:fintrack/core/sync/synced_table.dart';
import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/transactions/data/local_transaction_repository.dart';
import 'package:fintrack/features/transactions/data/mock_transaction_repository.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:fintrack/features/wallets/data/local_wallet_repository.dart';
import 'package:fintrack/features/wallets/data/mock_wallet_repository.dart';
import 'package:fintrack/features/wallets/data/wallet_models.dart';
import 'package:flutter_test/flutter_test.dart';

/// Remembers which rows each database write contained, and can be told to
/// fail, to prove that related rows are saved together or not at all.
class _RecordingStore extends InMemoryLocalStore {
  final writes = <List<String>>[];
  bool failNext = false;

  @override
  Future<void> writeLocalMany(List<({String entity, Map<String, dynamic> row})> items) async {
    if (failNext) {
      failNext = false;
      throw StateError('disk full');
    }
    writes.add([for (final i in items) i.entity]);
    return super.writeLocalMany(items);
  }
}

void main() {
  late _RecordingStore store;
  late LocalWalletRepository wallets;
  late LocalTransactionRepository txns;
  late Wallet cash;
  late Wallet bank;

  SyncedTable table(String entity) =>
      SyncedTable(entity: entity, local: store, currentUserId: () => 'user-1');

  Future<double> balance(String id) async =>
      (await wallets.getWallets()).firstWhere((w) => w.id == id).balance;

  AppTransaction tx({
    String id = '',
    required String walletId,
    EntryType type = EntryType.expense,
    required double amount,
  }) =>
      AppTransaction(
        id: id,
        walletId: walletId,
        categoryId: 'c-food',
        type: type,
        amount: amount,
        note: 'Koshary',
        occurredAt: DateTime(2026, 12, 5, 12),
      );

  setUp(() async {
    store = _RecordingStore();
    wallets = LocalWalletRepository(
      wallets: table('wallets'),
      transfers: table('transfers'),
      transactions: table('transactions'),
    );
    txns = LocalTransactionRepository(transactions: table('transactions'), wallets: table('wallets'));
    cash = await wallets.addWallet(name: 'Cash', type: WalletType.cash, openingBalance: 500);
    bank = await wallets.addWallet(name: 'CIB', type: WalletType.bank, openingBalance: 1000);
  });

  group('LocalTransactionRepository', () {
    test('add expense and income move the wallet balance', () async {
      await txns.add(tx(walletId: cash.id, amount: 85.5));
      expect(await balance(cash.id), 414.5);
      await txns.add(tx(walletId: cash.id, amount: 100, type: EntryType.income));
      expect(await balance(cash.id), 514.5);
    });

    test('add gets a new id and is readable', () async {
      final saved = await txns.add(tx(walletId: cash.id, amount: 10));
      expect(saved.id, isNotEmpty);
      expect((await txns.getById(saved.id))?.amount, 10);
    });

    test('overspending is rejected and nothing is saved', () async {
      await expectLater(txns.add(tx(walletId: cash.id, amount: 600)),
          throwsA(isA<InsufficientFundsException>()));
      expect(await txns.list(), isEmpty);
      expect(await balance(cash.id), 500);
    });

    test('update changes the difference only', () async {
      final saved = await txns.add(tx(walletId: cash.id, amount: 100));
      await txns.update(tx(id: saved.id, walletId: cash.id, amount: 150));
      expect(await balance(cash.id), 350);
    });

    test('moving a transaction to another wallet refunds the first', () async {
      final saved = await txns.add(tx(walletId: cash.id, amount: 100));
      await txns.update(tx(id: saved.id, walletId: bank.id, amount: 100));
      expect(await balance(cash.id), 500);
      expect(await balance(bank.id), 900);
    });

    test('delete gives the money back', () async {
      final saved = await txns.add(tx(walletId: cash.id, amount: 0.1));
      await txns.add(tx(walletId: cash.id, amount: 0.2));
      await txns.delete(saved.id);
      expect(await balance(cash.id), 499.8);
      expect((await txns.list()).length, 1);
    });

    test('watchByMonth only emits that month', () async {
      await txns.add(tx(walletId: cash.id, amount: 10));
      final nov = await txns.watchByMonth(DateTime(2026, 11)).first;
      final dec = await txns.watchByMonth(DateTime(2026, 12)).first;
      expect(nov, isEmpty);
      expect(dec.length, 1);
    });
  });

  group('LocalWalletRepository', () {
    test('transfer moves money and records it', () async {
      await wallets.transfer(fromWalletId: bank.id, toWalletId: cash.id, amount: 250.25);
      expect(await balance(bank.id), 749.75);
      expect(await balance(cash.id), 750.25);
      expect((await table('transfers').getAll()).single['amount'], 250.25);
    });

    test('transfer rejects same wallet, zero and overdraft', () async {
      await expectLater(wallets.transfer(fromWalletId: cash.id, toWalletId: cash.id, amount: 1),
          throwsArgumentError);
      await expectLater(wallets.transfer(fromWalletId: cash.id, toWalletId: bank.id, amount: 0),
          throwsArgumentError);
      await expectLater(wallets.transfer(fromWalletId: cash.id, toWalletId: bank.id, amount: 501),
          throwsA(isA<InsufficientFundsException>()));
    });

    test('adjustment rows do not stop a wallet from being deleted', () async {
      final row = await txns.add(AppTransaction(
        id: '',
        walletId: cash.id,
        type: EntryType.income,
        amount: 10,
        occurredAt: DateTime.now(),
        isAdjustment: true,
      ));
      expect((await txns.getById(row.id))!.isAdjustment, isTrue);
      await wallets.deleteWallet(cash.id);
      expect(await txns.getById(row.id), isNull);
    });

    test('a wallet with transactions cannot be deleted', () async {
      await txns.add(tx(walletId: cash.id, amount: 10));
      await expectLater(wallets.deleteWallet(cash.id), throwsA(isA<WalletInUseException>()));
      await wallets.deleteWallet(bank.id);
      expect((await wallets.getWallets()).map((w) => w.id), [cash.id]);
    });
  });

  test('mock transactions keep mock wallet balances in step', () async {
    final mockWallets = MockWalletRepository();
    final mockTxns = MockTransactionRepository(wallets: mockWallets);
    final saved = await mockTxns.add(tx(walletId: 'w-cash', amount: 50));
    expect(saved.id, isNotEmpty);
    expect((await mockWallets.getWallets()).firstWhere((w) => w.id == 'w-cash').balance, 800);
    await mockTxns.delete(saved.id);
    expect((await mockWallets.getWallets()).firstWhere((w) => w.id == 'w-cash').balance, 850);
  });

  group('all-or-nothing saves', () {
    test('a transaction and its wallet are one write', () async {
      store.writes.clear();
      final saved = await txns.add(tx(walletId: cash.id, amount: 50));
      expect(store.writes, [
        ['transactions', 'wallets'],
      ]);

      store.writes.clear();
      await txns.update(tx(id: saved.id, walletId: bank.id, amount: 70));
      expect(store.writes, [
        ['transactions', 'wallets', 'wallets'],
      ]);

      store.writes.clear();
      await txns.delete(saved.id);
      expect(store.writes, [
        ['transactions', 'wallets'],
      ]);
    });

    test('a transfer and both wallets are one write', () async {
      store.writes.clear();
      await wallets.transfer(fromWalletId: cash.id, toWalletId: bank.id, amount: 100);
      expect(store.writes, [
        ['transfers', 'wallets', 'wallets'],
      ]);
    });

    test('a failed write leaves the transaction and the balance untouched', () async {
      store.failNext = true;
      await expectLater(txns.add(tx(walletId: cash.id, amount: 50)), throwsStateError);
      expect(await txns.list(), isEmpty);
      expect(await balance(cash.id), 500);
    });

    test('a failed transfer leaves both wallets untouched', () async {
      store.failNext = true;
      await expectLater(
        wallets.transfer(fromWalletId: cash.id, toWalletId: bank.id, amount: 100),
        throwsStateError,
      );
      expect(await balance(cash.id), 500);
      expect(await balance(bank.id), 1000);
    });
  });
}
