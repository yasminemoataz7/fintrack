import '../../transactions/data/transaction_models.dart';
import '../../transactions/data/transaction_repository.dart';
import '../data/recurring_models.dart';
import '../data/recurring_rule_repository.dart';
import 'recurring_schedule.dart';

/// Creates the transactions that recurring rules owe, including everything
/// missed while the app was closed.
class RecurringRunner {
  RecurringRunner({required this.rules, required this.transactions});

  final RecurringRuleRepository rules;
  final TransactionRepository transactions;

  Future<int>? _running;
  bool _again = false;

  /// Returns how many transactions were created. A call made while a run is in
  /// progress shares it, and makes it look once more before finishing.
  Future<int> run({DateTime? now}) {
    final running = _running;
    if (running != null) {
      _again = true;
      return running;
    }
    return _running = _runUntilDone(now).whenComplete(() => _running = null);
  }

  Future<int> _runUntilDone(DateTime? now) async {
    var created = 0;
    do {
      _again = false;
      created += await _runDue(now ?? DateTime.now());
    } while (_again);
    return created;
  }

  Future<List<DateTime>> _history(String ruleId) async => [
        for (final t in await transactions.list())
          if (t.recurringRuleId == ruleId) t.occurredAt,
      ];

  Future<int> _runDue(DateTime now) async {
    final today = dateOnly(now);
    final anchors = <String, int>{};
    final stuck = <String>{};
    var created = 0;

    // One occurrence at a time, oldest first across all rules, so an
    // allowance is added before the bills that it pays for.
    while (true) {
      RecurringRule? due;
      for (final r in await rules.getRules()) {
        if (r.isActive && !stuck.contains(r.id) && !dateOnly(r.nextRunAt).isAfter(today)) {
          due = r;
          break; // sorted: the first one is the oldest
        }
      }
      if (due == null) return created;

      try {
        final anchor = anchors[due.id] ??= anchorDay(due, await _history(due.id));
        final id = occurrenceId(due.id, due.nextRunAt);
        // Already there if the app stopped before the rule was moved on, or
        // another phone created it.
        if (await transactions.getById(id) == null) {
          await transactions.add(
            AppTransaction(
              id: id,
              walletId: due.walletId,
              categoryId: due.categoryId,
              type: due.type,
              amount: due.amount,
              note: due.note,
              merchant: due.merchant,
              occurredAt: due.nextRunAt.isAfter(now) ? now : due.nextRunAt,
              recurringRuleId: due.id,
            ),
          );
          created++;
        }
        await rules.save(
          due.copyWith(nextRunAt: nextOccurrence(due.nextRunAt, due.frequency, anchor)),
        );
      } catch (_) {
        // Not enough money, or the wallet is gone: leave it due and try again
        // next time. Other rules still run.
        stuck.add(due.id);
      }
    }
  }

  /// Turns a paused rule back on. Dates that passed while it was paused are
  /// skipped, not created.
  Future<void> resume(RecurringRule rule, {DateTime? now}) async {
    final today = dateOnly(now ?? DateTime.now());
    final anchor = anchorDay(rule, await _history(rule.id));
    var next = rule.nextRunAt;
    while (dateOnly(next).isBefore(today)) {
      next = nextOccurrence(next, rule.frequency, anchor);
    }
    await rules.save(rule.copyWith(nextRunAt: next, isActive: true));
    await run(now: now);
  }
}

/// The id of the transaction for one date of one rule. It is the same on every
/// phone, so syncing can never produce two copies. Shaped like a UUID.
String occurrenceId(String ruleId, DateTime date) {
  final key = '$ruleId|${date.year}-${date.month}-${date.day}';

  // 32-bit FNV-1a, run four times with different seeds.
  String hash(int seed) {
    var h = 0x811c9dc5 ^ seed;
    for (final unit in key.codeUnits) {
      h = ((h ^ unit) * 0x01000193) & 0xffffffff;
    }
    return h.toRadixString(16).padLeft(8, '0');
  }

  final hex = '${hash(0)}${hash(1)}${hash(2)}${hash(3)}';
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-5${hex.substring(13, 16)}-'
      '8${hex.substring(17, 20)}-${hex.substring(20)}';
}
