import 'transaction_models.dart';

/// CONTRACT (M2 → M3 budgets, M5 reports, M1 categorisation).
/// The most depended-on interface in the project: agree it in week 1 and
/// don't change method names without telling everyone.
abstract class TransactionRepository {
  /// Saves a new transaction and updates its wallet balance.
  Future<AppTransaction> add(AppTransaction transaction);

  Future<void> update(AppTransaction transaction);

  Future<void> delete(String id);

  Future<AppTransaction?> getById(String id);

  /// Newest first.
  Future<List<AppTransaction>> list({TransactionFilter filter = const TransactionFilter()});

  /// Every transaction, newest first; emits again whenever something changes.
  Stream<List<AppTransaction>> watchAll();

  /// All transactions in the calendar month of [month], newest first;
  /// emits again whenever something changes.
  Stream<List<AppTransaction>> watchByMonth(DateTime month);
}
