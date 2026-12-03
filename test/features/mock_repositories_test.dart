import 'package:fintrack/features/categories/data/keyword_category_suggester.dart';
import 'package:fintrack/features/transactions/data/mock_transaction_repository.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:fintrack/features/wallets/data/mock_wallet_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MockWalletRepository.transfer', () {
    test('moves money between two wallets', () async {
      final repo = MockWalletRepository();
      await repo.transfer(fromWalletId: 'w-bank', toWalletId: 'w-cash', amount: 400);
      final wallets = {for (final w in await repo.getWallets()) w.id: w.balance};
      expect(wallets['w-bank'], 2000);
      expect(wallets['w-cash'], 1250);
    });

    test('rejects same wallet and overdraft', () async {
      final repo = MockWalletRepository();
      expect(() => repo.transfer(fromWalletId: 'w-cash', toWalletId: 'w-cash', amount: 1),
          throwsArgumentError);
      expect(() => repo.transfer(fromWalletId: 'w-voda', toWalletId: 'w-cash', amount: 10000),
          throwsArgumentError);
    });
  });

  test('watchByMonth only returns that month', () async {
    final now = DateTime(2026, 12, 25);
    final repo = MockTransactionRepository(now: now);
    final dec = await repo.watchByMonth(DateTime(2026, 12)).first;
    expect(dec, isNotEmpty);
    expect(dec.every((t) => t.occurredAt.month == 12), isTrue);
  });

  test('filter by search text', () async {
    final repo = MockTransactionRepository();
    final r = await repo.list(filter: const TransactionFilter(search: 'koshary'));
    expect(r.single.note, 'Koshary with friends');
  });

  test('keyword suggester knows Egyptian merchants', () async {
    final s = KeywordCategorySuggester();
    expect((await s.suggest('Uber to campus'))?.categoryId, 'c-transport');
    expect((await s.suggest('كشري التحرير'))?.categoryId, 'c-food');
    expect(await s.suggest('xyz'), isNull);
  });
}
