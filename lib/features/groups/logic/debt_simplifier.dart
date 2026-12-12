import '../data/group_models.dart';
import 'split_calculator.dart';

/// One payment that settles (part of) a debt: [from] pays [to] [amount] EGP.
class Payment {
  const Payment({required this.from, required this.to, required this.amount});

  final String from;
  final String to;
  final double amount;

  @override
  bool operator ==(Object other) =>
      other is Payment && other.from == from && other.to == to && other.amount == amount;

  @override
  int get hashCode => Object.hash(from, to, amount);

  @override
  String toString() => 'Payment($from → $to: $amount)';
}

/// Each person's net balance in a group, in piastres.
/// Positive = the group owes them money; negative = they owe the group.
///
/// - Paying an expense adds the full amount to the payer.
/// - Each split takes that person's share away from them.
/// - A settlement (A paid B back) moves A towards zero and B towards zero.
Map<String, int> netBalances({
  required Iterable<SharedExpense> expenses,
  Iterable<Settlement> settlements = const [],
  Iterable<String> members = const [],
}) {
  final balance = <String, int>{for (final m in members) m: 0};
  void add(String user, int piastres) => balance[user] = (balance[user] ?? 0) + piastres;

  for (final e in expenses) {
    add(e.paidBy, toPiastres(e.amount));
    for (final s in e.splits) {
      add(s.userId, -toPiastres(s.share));
    }
  }
  for (final s in settlements) {
    add(s.fromUser, toPiastres(s.amount));
    add(s.toUser, -toPiastres(s.amount));
  }
  return balance;
}

/// Debt simplification: turns net balances into as few payments as
/// possible ("who pays whom").
///
/// Greedy algorithm: repeatedly match the person who owes the most with the
/// person who is owed the most, and let them settle the smaller of the two
/// amounts. Each step clears at least one person, so a group of n people
/// needs at most n − 1 payments, instead of one payment per expense.
///
/// Ties are broken by user id so the result is always the same.
List<Payment> simplifyDebts(Map<String, int> balances) {
  final creditors = <MapEntry<String, int>>[];
  final debtors = <MapEntry<String, int>>[];
  for (final e in balances.entries) {
    if (e.value > 0) creditors.add(MapEntry(e.key, e.value));
    if (e.value < 0) debtors.add(MapEntry(e.key, -e.value));
  }

  int byAmountThenId(MapEntry<String, int> a, MapEntry<String, int> b) {
    final c = b.value.compareTo(a.value);
    return c != 0 ? c : a.key.compareTo(b.key);
  }

  final payments = <Payment>[];
  while (creditors.isNotEmpty && debtors.isNotEmpty) {
    creditors.sort(byAmountThenId);
    debtors.sort(byAmountThenId);
    final creditor = creditors.first;
    final debtor = debtors.first;
    final amount = creditor.value < debtor.value ? creditor.value : debtor.value;

    payments.add(Payment(from: debtor.key, to: creditor.key, amount: toEgp(amount)));

    creditors.removeAt(0);
    debtors.removeAt(0);
    if (creditor.value > amount) creditors.add(MapEntry(creditor.key, creditor.value - amount));
    if (debtor.value > amount) debtors.add(MapEntry(debtor.key, debtor.value - amount));
  }
  return payments;
}
