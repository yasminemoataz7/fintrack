import '../../../core/data/in_memory_table.dart';
import '../../../core/sync/synced_table.dart';
import '../../../core/utils/money.dart';
import '../../categories/data/category_models.dart';
import 'recurring_models.dart';

abstract class RecurringRuleRepository {
  /// All rules, the one due soonest first; emits again after every change.
  Stream<List<RecurringRule>> watchRules();

  Future<List<RecurringRule>> getRules();

  Future<RecurringRule?> getById(String id);

  /// Adds the rule when its id is empty, otherwise updates it.
  Future<RecurringRule> save(RecurringRule rule);

  /// Transactions already created by the rule are kept.
  Future<void> delete(String id);
}

List<RecurringRule> _sorted(Iterable<RecurringRule> rules) =>
    rules.toList()..sort((a, b) => a.nextRunAt.compareTo(b.nextRunAt));

void _validate(RecurringRule rule) {
  if (rule.amount <= 0) throw ArgumentError('Amount must be more than 0');
  if (rule.walletId.isEmpty) throw ArgumentError('Choose a wallet');
}

/// Offline-first rules (Drift + sync).
class LocalRecurringRuleRepository implements RecurringRuleRepository {
  LocalRecurringRuleRepository(this._rules);

  final SyncedTable _rules;

  static List<RecurringRule> _parse(List<Map<String, dynamic>> rows) =>
      _sorted(rows.map(RecurringRule.fromJson));

  @override
  Stream<List<RecurringRule>> watchRules() => _rules.watchAll().map(_parse);

  @override
  Future<List<RecurringRule>> getRules() async => _parse(await _rules.getAll());

  @override
  Future<RecurringRule?> getById(String id) async {
    final row = await _rules.get(id);
    return row == null ? null : RecurringRule.fromJson(row);
  }

  @override
  Future<RecurringRule> save(RecurringRule rule) async {
    _validate(rule);
    final old = rule.id.isEmpty ? null : await _rules.get(rule.id);
    final saved = await _rules.save({...?old, ...rule.toJson(), 'amount': roundMoney(rule.amount)});
    return RecurringRule.fromJson(saved);
  }

  @override
  Future<void> delete(String id) => _rules.delete(id);
}

/// In-memory rules. The samples are due in the future, so nothing is created
/// on app start in mock mode.
class MockRecurringRuleRepository implements RecurringRuleRepository {
  MockRecurringRuleRepository({DateTime? now, bool seed = true}) {
    if (!seed) return;
    final today = now ?? DateTime.now();
    DateTime inDays(int days) => DateTime(today.year, today.month, today.day + days, 12);
    _table
      ..insert(
        RecurringRule(
          id: 'r-rent',
          walletId: 'w-bank',
          categoryId: 'c-rent',
          type: EntryType.expense,
          amount: 2000,
          note: 'Rent share',
          frequency: RecurringFrequency.monthly,
          nextRunAt: inDays(11),
        ),
      )
      ..insert(
        RecurringRule(
          id: 'r-mobile',
          walletId: 'w-voda',
          categoryId: 'c-mobile',
          type: EntryType.expense,
          amount: 150,
          note: 'Vodafone recharge',
          frequency: RecurringFrequency.monthly,
          nextRunAt: inDays(21),
        ),
      );
  }

  final _table = InMemoryTable<RecurringRule>();

  @override
  Stream<List<RecurringRule>> watchRules() => _table.watch().map(_sorted);

  @override
  Future<List<RecurringRule>> getRules() async => _sorted(_table.rows);

  @override
  Future<RecurringRule?> getById(String id) async {
    for (final r in _table.rows) {
      if (r.id == id) return r;
    }
    return null;
  }

  @override
  Future<RecurringRule> save(RecurringRule rule) async {
    _validate(rule);
    if (rule.id.isEmpty) {
      final added = rule.copyWith(id: mockId('r-new'));
      _table.insert(added);
      return added;
    }
    _table.replaceWhere((r) => r.id == rule.id, rule);
    return rule;
  }

  @override
  Future<void> delete(String id) async => _table.removeWhere((r) => r.id == id);
}
