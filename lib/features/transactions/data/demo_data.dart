import 'dart:math';

import '../../categories/data/category_models.dart';
import 'transaction_models.dart';

/// About three months of realistic student transactions, for trying out
/// reports and the spending forecast (M5) and for the demo.
///
/// Covers the [days] days before [today]. The same arguments always give the
/// same list. Wallet and category ids are the mock ones; tool/seed_data.dart
/// turns the list into SQL for a real project.
List<AppTransaction> demoTransactions(DateTime today, {int days = 90, int seed = 7}) {
  final random = Random(seed);
  final out = <AppTransaction>[];

  /// A whole number of pounds from [min] to [max], in steps of 5.
  double between(int min, int max) => (min + 5 * random.nextInt((max - min) ~/ 5 + 1)).toDouble();

  for (var ago = days; ago >= 1; ago--) {
    final date = DateTime(today.year, today.month, today.day - ago, 12);

    void add(
      double amount,
      String category,
      String wallet,
      String note, {
      EntryType type = EntryType.expense,
    }) =>
        out.add(
          AppTransaction(
            id: 'demo-${out.length}',
            walletId: wallet,
            categoryId: category,
            type: type,
            amount: amount,
            note: note,
            occurredAt: date,
          ),
        );

    // Money in.
    if (date.day == 1) {
      add(4500, 'c-allowance', 'w-bank', 'Monthly allowance', type: EntryType.income);
    }
    if (date.day == 10 || date.day == 24) {
      add(500, 'c-tutoring', 'w-cash', 'Tutoring session', type: EntryType.income);
    }

    // Monthly bills.
    if (date.day == 2) add(1500, 'c-rent', 'w-bank', 'Rent share');
    if (date.day == 5) add(150, 'c-mobile', 'w-voda', 'Vodafone recharge');
    if (date.day == 12) add(90, 'c-subs', 'w-bank', 'Music subscription');

    // Everyday spending.
    if (date.weekday == DateTime.friday) {
      add(between(150, 300), 'c-groceries', 'w-bank', 'Carrefour');
    }
    final classDay = date.weekday != DateTime.friday && date.weekday != DateTime.saturday;
    if (classDay) add(between(15, 50), 'c-transport', 'w-voda', 'Uber to campus');
    if (random.nextDouble() < 0.75) {
      add(between(40, 120), 'c-food', 'w-cash', random.nextBool() ? 'Koshary' : 'Talabat order');
    }
    if (random.nextDouble() < 0.1) add(between(80, 200), 'c-fun', 'w-cash', 'Cinema');
    if (random.nextDouble() < 0.07) add(between(40, 150), 'c-education', 'w-cash', 'Printing notes');

    // Two unusually expensive days, for anomaly detection.
    if (ago == 50) add(1200, 'c-shopping', 'w-bank', 'New shoes');
    if (ago == 17) add(900, 'c-health', 'w-bank', 'Dentist');
  }
  return out;
}
