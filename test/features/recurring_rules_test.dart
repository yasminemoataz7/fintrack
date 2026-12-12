import 'package:fintrack/app.dart';
import 'package:fintrack/core/providers.dart';
import 'package:fintrack/core/sync/in_memory_local_store.dart';
import 'package:fintrack/core/sync/synced_table.dart';
import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/recurring/data/recurring_models.dart';
import 'package:fintrack/features/recurring/data/recurring_rule_repository.dart';
import 'package:fintrack/features/recurring/logic/recurring_runner.dart';
import 'package:fintrack/features/recurring/logic/recurring_schedule.dart';
import 'package:fintrack/features/transactions/data/local_transaction_repository.dart';
import 'package:fintrack/features/wallets/data/local_wallet_repository.dart';
import 'package:fintrack/features/wallets/data/wallet_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('dates', () {
    DateTime step(DateTime from, RecurringFrequency f, [int? anchor]) =>
        nextOccurrence(from, f, anchor ?? from.day);

    test('daily, weekly, monthly and yearly', () {
      final d = DateTime(2026, 12, 31, 12);
      expect(step(d, RecurringFrequency.daily), DateTime(2027, 1, 1, 12));
      expect(step(d, RecurringFrequency.weekly), DateTime(2027, 1, 7, 12));
      expect(step(d, RecurringFrequency.monthly), DateTime(2027, 1, 31, 12));
      expect(step(d, RecurringFrequency.yearly), DateTime(2027, 12, 31, 12));
    });

    test('the 31st falls on the last day of short months, then comes back', () {
      final feb = step(DateTime(2027, 1, 31, 12), RecurringFrequency.monthly, 31);
      expect(feb, DateTime(2027, 2, 28, 12));
      expect(step(feb, RecurringFrequency.monthly, 31), DateTime(2027, 3, 31, 12));
    });
  });

  group('runner (offline-first repositories)', () {
    late LocalRecurringRuleRepository rules;
    late LocalTransactionRepository transactions;
    late LocalWalletRepository wallets;
    late RecurringRunner runner;
    late Wallet wallet;

    setUp(() async {
      final store = InMemoryLocalStore();
      SyncedTable table(String entity) =>
          SyncedTable(entity: entity, local: store, currentUserId: () => 'u');
      rules = LocalRecurringRuleRepository(table('recurring_rules'));
      transactions = LocalTransactionRepository(
        transactions: table('transactions'),
        wallets: table('wallets'),
      );
      wallets = LocalWalletRepository(
        wallets: table('wallets'),
        transfers: table('transfers'),
        transactions: table('transactions'),
      );
      runner = RecurringRunner(rules: rules, transactions: transactions);
      wallet = await wallets.addWallet(name: 'Cash', type: WalletType.cash, openingBalance: 1000);
    });

    Future<RecurringRule> addRule(
      DateTime next, {
      RecurringFrequency frequency = RecurringFrequency.monthly,
      double amount = 100,
      EntryType type = EntryType.expense,
      bool isActive = true,
    }) =>
        rules.save(
          RecurringRule(
            id: '',
            walletId: wallet.id,
            categoryId: 'c',
            type: type,
            amount: amount,
            note: 'Rent',
            frequency: frequency,
            nextRunAt: next,
            isActive: isActive,
          ),
        );

    Future<double> balance() async => (await wallets.getWallets()).single.balance;

    Future<List<DateTime>> dates() async =>
        (await transactions.list()).map((t) => t.occurredAt).toList().reversed.toList();

    final now = DateTime(2026, 4, 15, 18);

    test('catches up every missed date and marks the rule id', () async {
      final rule = await addRule(DateTime(2026, 1, 31, 12));

      expect(await runner.run(now: now), 3);

      expect(await dates(), [
        DateTime(2026, 1, 31, 12),
        DateTime(2026, 2, 28, 12),
        DateTime(2026, 3, 31, 12),
      ]);
      expect((await transactions.list()).every((t) => t.recurringRuleId == rule.id), isTrue);
      expect((await rules.getById(rule.id))!.nextRunAt, DateTime(2026, 4, 30, 12));
      expect(await balance(), 700);
    });

    test('keeps the 31st across separate runs', () async {
      final rule = await addRule(DateTime(2026, 1, 31, 12));
      await runner.run(now: DateTime(2026, 1, 31, 18));
      await runner.run(now: DateTime(2026, 2, 28, 18));

      expect((await rules.getById(rule.id))!.nextRunAt, DateTime(2026, 3, 31, 12));
    });

    test('running again, even twice at once, creates nothing twice', () async {
      await addRule(DateTime(2026, 4, 1, 12), frequency: RecurringFrequency.weekly);

      await Future.wait([runner.run(now: now), runner.run(now: now)]);
      expect(await runner.run(now: now), 0);

      expect(await dates(), hasLength(3)); // April 1, 8 and 15
      expect(await balance(), 700);
    });

    test('a rule that was not moved on does not create its transaction again', () async {
      final rule = await addRule(DateTime(2026, 4, 10, 12));
      await runner.run(now: now);
      await rules.save(rule); // as if the app had stopped before saving the new date

      expect(await runner.run(now: now), 0);
      expect(await dates(), hasLength(1));
      expect(await balance(), 900);
      expect((await rules.getById(rule.id))!.nextRunAt, DateTime(2026, 5, 10, 12));
    });

    test('due today is created, with a time that is not in the future', () async {
      await addRule(DateTime(2026, 4, 15, 12));
      final morning = DateTime(2026, 4, 15, 8);

      expect(await runner.run(now: morning), 1);
      expect(await dates(), [morning]);
    });

    test('future and paused rules create nothing', () async {
      await addRule(DateTime(2026, 4, 16, 12));
      await addRule(DateTime(2026, 1, 1, 12), isActive: false);

      expect(await runner.run(now: now), 0);
    });

    test('without enough money the date stays due until the wallet is topped up', () async {
      final rent = await addRule(DateTime(2026, 4, 1, 12), amount: 1500);
      await addRule(DateTime(2026, 4, 2, 12), amount: 50);

      expect(await runner.run(now: now), 1); // the other rule still runs
      expect((await rules.getById(rent.id))!.nextRunAt, DateTime(2026, 4, 1, 12));
      expect(await balance(), 950);

      // Income dated before the rent is added first and pays for it.
      await addRule(DateTime(2026, 3, 30, 12), amount: 600, type: EntryType.income);
      expect(await runner.run(now: now), 2);
      expect(await balance(), 50);
    });

    test('resume skips the dates that passed while paused', () async {
      final rule = await addRule(DateTime(2026, 1, 20, 12), isActive: false);

      await runner.resume(rule, now: now);

      final saved = (await rules.getById(rule.id))!;
      expect(saved.isActive, isTrue);
      expect(saved.nextRunAt, DateTime(2026, 4, 20, 12));
      expect(await dates(), isEmpty);
    });

    test('occurrence ids are stable, differ by date and look like UUIDs', () {
      final id = occurrenceId('rule', DateTime(2026, 4, 1, 12));
      expect(occurrenceId('rule', DateTime(2026, 4, 1)), id);
      expect(occurrenceId('rule', DateTime(2026, 4, 2)), isNot(id));
      expect(occurrenceId('other', DateTime(2026, 4, 1)), isNot(id));
      expect(id, matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-5[0-9a-f]{3}-8[0-9a-f]{3}-[0-9a-f]{12}$')));
    });
  });

  testWidgets('add a rule due today, then pause it', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [useMocksProvider.overrideWithValue(true)],
        child: const FinTrackApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-recurring')));
    await tester.pumpAndSettle();
    expect(find.byType(Switch), findsNWidgets(2)); // the sample rules

    await tester.tap(find.byKey(const Key('add-rule')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('rule-amount')), '40');
    await tester.enterText(find.byKey(const Key('rule-note')), 'Bus pass');
    await tester.tap(find.byType(ChoiceChip).at(RecurringFrequency.values.length)); // a category
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('rule-save')));
    await tester.tap(find.byKey(const Key('rule-save')));
    await tester.pumpAndSettle();

    expect(find.text('Bus pass'), findsOneWidget);
    expect(find.byType(Switch), findsNWidgets(3));

    // Pause the new rule using its own switch.
    final busSwitch = find.descendant(
      of: find.ancestor(of: find.text('Bus pass'), matching: find.byType(ListTile)),
      matching: find.byType(Switch),
    );
    await tester.tap(busSwitch);
    await tester.pumpAndSettle();
    expect(find.text('Paused'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Bus pass'), findsOneWidget); // the transaction on Home
  });
}
