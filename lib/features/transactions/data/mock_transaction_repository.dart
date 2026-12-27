import '../../../core/data/in_memory_table.dart';
import '../../categories/data/category_models.dart';
import '../../wallets/data/mock_wallet_repository.dart';
import 'transaction_models.dart';
import 'transaction_repository.dart';

/// In-memory transactions with a few weeks of realistic sample data,
/// so budgets (M3) and reports (M5) have something to show.
class MockTransactionRepository implements TransactionRepository {
  MockTransactionRepository({DateTime? now, this.wallets}) {
    final today = now ?? DateTime.now();
    for (final t in _sample(today)) {
      _table.insert(t);
    }
  }

  final _table = InMemoryTable<AppTransaction>();

  /// When given, add / update / delete move wallet balances like the real
  /// repository does. The sample data is already counted in the mock balances.
  final MockWalletRepository? wallets;

  static List<AppTransaction> _sample(DateTime today) {
    DateTime d(int daysAgo) => today.subtract(Duration(days: daysAgo));
    AppTransaction e(String id, int daysAgo, double amount, String cat, String wallet, String note) =>
        AppTransaction(
          id: id,
          walletId: wallet,
          categoryId: cat,
          type: EntryType.expense,
          amount: amount,
          note: note,
          occurredAt: d(daysAgo),
        );
    return [
      AppTransaction(
        id: 't-allow',
        walletId: 'w-bank',
        categoryId: 'c-allowance',
        type: EntryType.income,
        amount: 3000,
        note: 'Monthly allowance',
        occurredAt: d(20),
      ),
      e('t-1', 19, 2000, 'c-rent', 'w-bank', 'Rent share'),
      e('t-2', 15, 85, 'c-food', 'w-cash', 'Koshary with friends'),
      e('t-3', 12, 60, 'c-transport', 'w-voda', 'Uber to campus'),
      e('t-4', 9, 150, 'c-mobile', 'w-voda', 'Vodafone recharge'),
      e('t-5', 6, 320, 'c-groceries', 'w-bank', 'Carrefour'),
      // Extra income (not the allowance): M3 asks how to use it.
      AppTransaction(
        id: 't-tutor',
        walletId: 'w-voda',
        categoryId: 'c-tutoring',
        type: EntryType.income,
        amount: 500,
        note: 'Tutoring session',
        occurredAt: d(4),
      ),
      e('t-6', 3, 120, 'c-education', 'w-cash', 'Printing notes'),
      e('t-7', 1, 95, 'c-food', 'w-cash', 'Talabat order'),
    ];
  }

  @override
  Future<AppTransaction> add(AppTransaction transaction) async {
    if (transaction.amount <= 0) throw ArgumentError('Amount must be more than 0');
    final t = transaction.id.isEmpty ? _withId(transaction, mockId('t-new')) : transaction;
    wallets?.adjustBalance(t.walletId, t.signedAmount);
    _table.insert(t);
    return t;
  }

  @override
  Future<void> update(AppTransaction transaction) async {
    if (transaction.amount <= 0) throw ArgumentError('Amount must be more than 0');
    final old = await getById(transaction.id);
    if (old == null) throw StateError('Transaction not found');
    final w = wallets;
    if (w != null) {
      w.adjustBalance(old.walletId, -old.signedAmount);
      try {
        w.adjustBalance(transaction.walletId, transaction.signedAmount);
      } catch (_) {
        w.adjustBalance(old.walletId, old.signedAmount); // roll back
        rethrow;
      }
    }
    _table.replaceWhere((t) => t.id == transaction.id, transaction);
  }

  @override
  Future<void> delete(String id) async {
    final old = await getById(id);
    if (old == null) return;
    wallets?.adjustBalance(old.walletId, -old.signedAmount);
    _table.removeWhere((t) => t.id == id);
  }

  static AppTransaction _withId(AppTransaction t, String id) => AppTransaction(
        id: id,
        walletId: t.walletId,
        categoryId: t.categoryId,
        type: t.type,
        amount: t.amount,
        note: t.note,
        merchant: t.merchant,
        occurredAt: t.occurredAt,
        receiptUrl: t.receiptUrl,
        aiConfidence: t.aiConfidence,
        recurringRuleId: t.recurringRuleId,
        isAdjustment: t.isAdjustment,
      );

  @override
  Future<AppTransaction?> getById(String id) async {
    for (final t in _table.rows) {
      if (t.id == id) return t;
    }
    return null;
  }

  List<AppTransaction> _sorted(Iterable<AppTransaction> items) =>
      items.toList()..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));

  @override
  Future<List<AppTransaction>> list({TransactionFilter filter = const TransactionFilter()}) async =>
      _sorted(_table.rows.where(filter.matches));

  @override
  Stream<List<AppTransaction>> watchAll() => _table.watch().map(_sorted);

  @override
  Stream<List<AppTransaction>> watchByMonth(DateTime month) {
    final f = TransactionFilter(
      from: DateTime(month.year, month.month),
      to: DateTime(month.year, month.month + 1),
    );
    return _table.watch().map((all) => _sorted(all.where(f.matches)));
  }
}
