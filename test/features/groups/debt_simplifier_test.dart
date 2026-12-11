import 'package:fintrack/features/groups/data/group_models.dart';
import 'package:fintrack/features/groups/logic/debt_simplifier.dart';
import 'package:flutter_test/flutter_test.dart';

SharedExpense expense(String paidBy, double amount, Map<String, double> shares) => SharedExpense(
      id: 'e',
      groupId: 'g',
      paidBy: paidBy,
      amount: amount,
      splitType: SplitType.exact,
      occurredAt: DateTime(2026, 12, 1),
      splits: [for (final e in shares.entries) ExpenseSplit(userId: e.key, share: e.value)],
    );

Settlement paid(String from, String to, double amount) => Settlement(
    id: 's', groupId: 'g', fromUser: from, toUser: to, amount: amount, settledAt: DateTime(2026, 12, 2));

void main() {
  group('netBalances', () {
    test('payer gets the amount, everyone loses their share', () {
      final b = netBalances(expenses: [
        expense('a', 300, {'a': 100, 'b': 100, 'c': 100}),
      ]);
      expect(b, {'a': 20000, 'b': -10000, 'c': -10000});
    });

    test('settlements move both people towards zero', () {
      final b = netBalances(
        expenses: [expense('a', 300, {'a': 100, 'b': 100, 'c': 100})],
        settlements: [paid('b', 'a', 100)],
      );
      expect(b, {'a': 10000, 'b': 0, 'c': -10000});
    });

    test('members without expenses are listed at zero', () {
      final b = netBalances(expenses: const [], members: ['a', 'b']);
      expect(b, {'a': 0, 'b': 0});
    });

    test('balances always add up to zero', () {
      final b = netBalances(expenses: [
        expense('a', 6000, {'a': 2000, 'b': 2000, 'c': 2000}),
        expense('b', 450, {'a': 150, 'b': 200, 'c': 100}),
        expense('c', 900, {'a': 450, 'b': 270, 'c': 180}),
      ], settlements: [
        paid('c', 'a', 500),
      ]);
      expect(b.values.fold<int>(0, (x, y) => x + y), 0);
      expect(b, {'a': 290000, 'b': -202000, 'c': -88000});
    });
  });

  group('simplifyDebts', () {
    test('a chain A→B→C becomes one payment A→C', () {
      // A owes B 10, B owes C 10 → net: A −10, B 0, C +10.
      final payments = simplifyDebts({'a': -1000, 'b': 0, 'c': 1000});
      expect(payments, [const Payment(from: 'a', to: 'c', amount: 10)]);
    });

    test('nobody owes anything → no payments', () {
      expect(simplifyDebts({'a': 0, 'b': 0}), isEmpty);
      expect(simplifyDebts({}), isEmpty);
    });

    test('the flat example: two people pay the one who is owed', () {
      final payments = simplifyDebts({'me': 290000, 'omar': -202000, 'nour': -88000});
      expect(payments, [
        const Payment(from: 'omar', to: 'me', amount: 2020),
        const Payment(from: 'nour', to: 'me', amount: 880),
      ]);
    });

    test('at most n − 1 payments and every balance ends at zero', () {
      final balances = {'a': 5000, 'b': 2500, 'c': -1000, 'd': -3000, 'e': -3500};
      final payments = simplifyDebts(balances);
      expect(payments.length, lessThanOrEqualTo(balances.length - 1));

      final after = Map.of(balances);
      for (final p in payments) {
        after[p.from] = after[p.from]! + (p.amount * 100).round();
        after[p.to] = after[p.to]! - (p.amount * 100).round();
      }
      expect(after.values.every((v) => v == 0), isTrue);
    });

    test('fewer payments than paying back each expense separately', () {
      // Four people each paid for a dinner split four ways: 12 debts,
      // but net balances need far fewer payments.
      final expenses = [
        expense('a', 400, {'a': 100, 'b': 100, 'c': 100, 'd': 100}),
        expense('b', 200, {'a': 50, 'b': 50, 'c': 50, 'd': 50}),
        expense('c', 120, {'a': 30, 'b': 30, 'c': 30, 'd': 30}),
        expense('d', 80, {'a': 20, 'b': 20, 'c': 20, 'd': 20}),
      ];
      final payments = simplifyDebts(netBalances(expenses: expenses));
      expect(payments.length, lessThanOrEqualTo(3));
      expect(payments.every((p) => p.to == 'a' || p.to == 'b'), isTrue);
    });

    test('same input always gives the same payments', () {
      final b = {'x': -500, 'y': -500, 'z': 1000};
      expect(simplifyDebts(b), simplifyDebts(Map.of(b)));
    });
  });
}
