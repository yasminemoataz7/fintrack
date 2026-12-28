import 'dart:io';

import 'package:fintrack/core/providers.dart';
import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/groups/data/group_models.dart';
import 'package:fintrack/features/groups/data/mock_group_repository.dart';
import 'package:fintrack/features/groups/logic/debt_simplifier.dart';
import 'package:fintrack/features/groups/logic/group_providers.dart';
import 'package:fintrack/features/groups/ui/settle_up_sheet.dart';
import 'package:fintrack/features/transactions/data/mock_transaction_repository.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:fintrack/features/transactions/logic/transaction_providers.dart';
import 'package:fintrack/features/wallets/data/mock_wallet_repository.dart';
import 'package:fintrack/features/wallets/logic/wallet_providers.dart';
import 'package:fintrack/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Finder byKey(String k) => find.byKey(Key(k));

class _Groups extends MockGroupRepository {
  _Groups({this.offline = false});
  final bool offline;
  final saved = <Settlement>[];

  @override
  Future<Settlement> addSettlement(Settlement settlement) async {
    if (offline) throw const SocketException('Failed host lookup');
    saved.add(settlement);
    return settlement;
  }
}

class _FailingTransactions extends MockTransactionRepository {
  _FailingTransactions({super.wallets});

  @override
  Future<AppTransaction> add(AppTransaction transaction) => Future.error(StateError('disk full'));
}

void main() {
  final me = MockGroupRepository.me.userId;
  late MockWalletRepository wallets;
  late MockTransactionRepository transactions;
  late int before;

  Future<double> balance(String id) async =>
      (await wallets.getWallets()).firstWhere((w) => w.id == id).balance;

  /// Newest first, so the ones added by the test come before the samples.
  Future<List<AppTransaction>> added() async {
    final all = await transactions.list();
    return all.take(all.length - before).toList();
  }

  /// Opens the real pop-up; the mock wallets are Cash 850, CIB Card 2,400 and
  /// Vodafone Cash 300.
  Future<void> open(
    WidgetTester tester,
    _Groups groups, {
    double amount = 200,
    bool walletFails = false,
    Locale locale = const Locale('en'),
    Size size = const Size(400, 1000),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    wallets = MockWalletRepository();
    transactions =
        walletFails ? _FailingTransactions(wallets: wallets) : MockTransactionRepository(wallets: wallets);
    before = (await transactions.list()).length;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        useMocksProvider.overrideWithValue(true),
        groupRepositoryProvider.overrideWithValue(groups),
        walletRepositoryProvider.overrideWithValue(wallets),
        transactionRepositoryProvider.overrideWithValue(transactions),
      ],
      child: MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showSettleUpSheet(
                context,
                groupId: 'grp-flat',
                payment: Payment(from: me, to: 'u-omar', amount: amount),
                title: 'title',
                walletNote: 'You paid Omar',
                fromName: 'A',
                toName: 'B',
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(byKey(key));
    await tester.pumpAndSettle();
    await tester.tap(byKey(key));
    await tester.pumpAndSettle();
  }

  testWidgets('switched off: only the group changes', (tester) async {
    final groups = _Groups();
    await open(tester, groups);
    await tap(tester, 'pay-from-wallet');
    expect(byKey('settle-wallet-note'), findsOneWidget);
    await tap(tester, 'settle-save');
    expect(groups.saved, hasLength(1));
    expect(await added(), isEmpty);
    expect(await balance('w-cash'), 850);
  });

  testWidgets('paying a friend takes the money from the chosen wallet', (tester) async {
    final groups = _Groups();
    await open(tester, groups);
    await tap(tester, 'settle-wallet-w-voda');
    await tester.enterText(byKey('settle-amount'), '150'); // a partial payment
    await tap(tester, 'settle-save');

    expect(groups.saved.single.amount, 150);
    final tx = (await added()).single;
    expect((tx.type, tx.amount, tx.note, tx.categoryId), (EntryType.expense, 150, 'You paid Omar', 'c-other'));
    expect(await balance('w-voda'), 150);
    expect(await balance('w-cash'), 850);
    expect(find.text('Payment saved'), findsOneWidget);
  });

  testWidgets('on by default, from the first wallet with enough money', (tester) async {
    await open(tester, _Groups(), amount: 1000); // Cash only has 850
    expect(tester.widget<ChoiceChip>(byKey('settle-wallet-w-bank')).selected, isTrue);
    await tester.enterText(byKey('settle-amount'), '100');
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(byKey('settle-wallet-w-cash')).selected, isTrue);
    await tap(tester, 'settle-save');
    expect(await balance('w-cash'), 750);
  });

  testWidgets('not enough money: nothing is saved anywhere', (tester) async {
    final groups = _Groups();
    await open(tester, groups, amount: 500);
    await tap(tester, 'settle-wallet-w-voda'); // only 300
    await tap(tester, 'settle-save');
    expect(find.text('Not enough money in this wallet'), findsOneWidget);
    expect(groups.saved, isEmpty);
    expect(await added(), isEmpty);
  });

  testWidgets('offline: the wallet is not touched', (tester) async {
    await open(tester, _Groups(offline: true));
    await tap(tester, 'settle-save');
    expect(byKey('settle-error'), findsOneWidget);
    expect(await added(), isEmpty);
    expect(await balance('w-cash'), 850);
  });

  testWidgets('wallet fails after the payment is saved: closes and says so', (tester) async {
    final groups = _Groups();
    await open(tester, groups, walletFails: true);
    await tap(tester, 'settle-save');
    expect(byKey('settle-save'), findsNothing); // can't be recorded twice
    expect(groups.saved, hasLength(1));
    expect(find.textContaining("your wallet wasn't updated"), findsOneWidget);
  });

  testWidgets('fits sideways and in Arabic', (tester) async {
    await open(tester, _Groups(), locale: const Locale('ar'), size: const Size(640, 360));
    expect(find.text('الخصم من محفظتي'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
