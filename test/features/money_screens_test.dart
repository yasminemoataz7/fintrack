import 'package:fintrack/app.dart';
import 'package:fintrack/core/providers.dart';
import 'package:fintrack/core/router/routes.dart';
import 'package:fintrack/core/utils/money.dart';
import 'package:fintrack/features/transactions/ui/home_screen.dart';
import 'package:fintrack/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Widget tests for the add / edit transaction, wallets and transfer screens.
/// Mock wallets: Cash 850, CIB Card 2400, Vodafone Cash 300 (total 3550).
void main() {
  final t = lookupAppLocalizations(const Locale('en'));
  String money(num v) => formatEgp(v, locale: 'en');

  Future<void> open(WidgetTester tester, [String? route, Size size = const Size(800, 1800)]) async {
    // Tall screen by default, so every form fits without scrolling.
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [useMocksProvider.overrideWithValue(true)],
        child: const FinTrackApp(),
      ),
    );
    await tester.pumpAndSettle();
    if (route != null) {
      GoRouter.of(tester.element(find.byType(HomeScreen))).push(route);
      await tester.pumpAndSettle();
    }
  }

  // The balance card's total. Matching by text alone is not safe: the mock
  // income for the month can add up to the same amount, depending on the date.
  String total(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('home-total'))).data!;

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  group('add transaction screen', () {
    Future<void> fill(WidgetTester tester, String amount) async {
      await tap(tester, find.byKey(const Key('home-add-transaction')));
      await tester.enterText(find.byKey(const Key('tx-amount')), amount);
      await tester.enterText(find.byKey(const Key('tx-note')), 'Test lunch');
      await tester.pumpAndSettle();
    }

    testWidgets('saves an expense, then edits and deletes it', (tester) async {
      await open(tester);
      expect(total(tester), money(3550));

      await fill(tester, '50');
      await tap(tester, find.widgetWithText(ChoiceChip, 'Health'));
      await tap(tester, find.byKey(const Key('tx-save')));
      expect(find.text('Test lunch'), findsOneWidget);
      expect(total(tester), money(3500));

      await tap(tester, find.text('Test lunch'));
      await tester.enterText(find.byKey(const Key('tx-amount')), '80');
      await tap(tester, find.byKey(const Key('tx-save')));
      expect(total(tester), money(3470));

      await tap(tester, find.text('Test lunch'));
      await tap(tester, find.byTooltip(t.delete));
      await tap(tester, find.widgetWithText(TextButton, t.delete));
      expect(find.text('Test lunch'), findsNothing);
      expect(total(tester), money(3550));
    });

    testWidgets('does not save without a category', (tester) async {
      await open(tester);
      await fill(tester, '50');
      await tap(tester, find.byKey(const Key('tx-save')));
      expect(find.text(t.pickCategory), findsOneWidget);
      expect(find.byKey(const Key('tx-save')), findsOneWidget);
    });

    testWidgets('refuses to spend more than the wallet holds', (tester) async {
      await open(tester);
      await fill(tester, '9999');
      await tap(tester, find.widgetWithText(ChoiceChip, 'Health'));
      await tap(tester, find.byKey(const Key('tx-save')));
      expect(find.text(t.notEnoughMoney), findsOneWidget);
      expect(find.byKey(const Key('tx-save')), findsOneWidget);
    });
  });

  group('wallets screen', () {
    testWidgets('shows balances, adds a wallet and deletes it', (tester) async {
      await open(tester, Routes.wallets);
      expect(find.text(money(3550)), findsOneWidget);
      expect(find.text(money(2400)), findsOneWidget);

      await tap(tester, find.widgetWithText(FloatingActionButton, t.addWallet));
      await tester.enterText(field(t.walletName), 'Savings');
      await tester.enterText(field(t.openingBalance), '450');
      await tap(tester, find.text(t.save));
      expect(find.text('Savings'), findsOneWidget);
      expect(find.text(money(4000)), findsOneWidget);

      // The starting money shows in the feed.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text(t.openingBalanceEntry), findsOneWidget);
      GoRouter.of(tester.element(find.byType(HomeScreen))).push(Routes.wallets);
      await tester.pumpAndSettle();

      await tap(tester, find.text('Savings'));
      await tap(tester, find.text(t.delete));
      await tap(
        tester,
        find.descendant(of: find.byType(AlertDialog), matching: find.text(t.delete)),
      );
      expect(find.text('Savings'), findsNothing);
      expect(find.text(money(3550)), findsOneWidget);
    });

    testWidgets('adjust balance records the difference as a correction', (tester) async {
      await open(tester, Routes.wallets);
      await tap(tester, find.widgetWithText(ListTile, 'Cash').first);
      await tap(tester, find.byKey(const Key('adjust-balance')));
      await tester.enterText(find.byKey(const Key('adjust-balance-field')), '900');
      await tap(tester, find.widgetWithText(TextButton, t.save));
      expect(find.text(money(900)), findsOneWidget);
      expect(find.text(money(3600)), findsOneWidget);

      // Down again: an expense, still one entry per correction.
      await tap(tester, find.widgetWithText(ListTile, 'Cash').first);
      await tap(tester, find.byKey(const Key('adjust-balance')));
      await tester.enterText(find.byKey(const Key('adjust-balance-field')), '800');
      await tap(tester, find.widgetWithText(TextButton, t.save));
      expect(find.text(money(800)), findsOneWidget);
      expect(find.text(money(3500)), findsOneWidget);
    });

    testWidgets('a correction is left out of the totals and can be edited', (tester) async {
      await open(tester);
      // Income and expense on the balance card, before the correction.
      List<String?> card() => tester
          .widgetList<Text>(find.descendant(of: find.byType(Card).first, matching: find.byType(Text)))
          .map((w) => w.data)
          .toList();
      final before = card();

      GoRouter.of(tester.element(find.byType(HomeScreen))).push(Routes.wallets);
      await tester.pumpAndSettle();
      await tap(tester, find.widgetWithText(ListTile, 'Cash').first);
      await tap(tester, find.byKey(const Key('adjust-balance')));
      await tester.enterText(find.byKey(const Key('adjust-balance-field')), '900');
      await tap(tester, find.widgetWithText(TextButton, t.save));
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(total(tester), money(3600));
      expect(card(), [for (final s in before) s == money(3550) ? money(3600) : s]);

      // Saving it again needs no category and keeps it a correction.
      await tap(tester, find.text(t.balanceCorrection));
      expect(find.byType(ChoiceChip), findsNWidgets(3)); // the wallets only
      await tap(tester, find.byKey(const Key('tx-save')));
      expect(find.text(t.balanceCorrection), findsOneWidget);
      expect(card(), [for (final s in before) s == money(3550) ? money(3600) : s]);
    });

    testWidgets('adjust balance needs a number', (tester) async {
      await open(tester, Routes.wallets);
      await tap(tester, find.widgetWithText(ListTile, 'Cash').first);
      await tap(tester, find.byKey(const Key('adjust-balance')));
      await tap(tester, find.widgetWithText(TextButton, t.save));
      expect(find.byKey(const Key('adjust-balance-field')), findsOneWidget);
      expect(find.text('${t.realBalance} is required'), findsOneWidget);
      expect(find.text(money(850)), findsOneWidget);
    });

    testWidgets('requires a wallet name', (tester) async {
      await open(tester, Routes.wallets);
      await tap(tester, find.widgetWithText(FloatingActionButton, t.addWallet));
      await tap(tester, find.text(t.save));
      expect(find.text('${t.walletName} is required'), findsOneWidget);
    });
  });

  group('home details', () {
    testWidgets('shows the allowance and marks income with +', (tester) async {
      await open(tester);
      final line = tester.widget<Text>(find.byKey(const Key('home-allowance'))).data!;
      expect(line, contains(money(3000)));
      expect(find.textContaining('+${money(500)}'), findsWidgets);
    });

    testWidgets('does not repeat the category when it is the title', (tester) async {
      await open(tester);
      await tap(tester, find.byKey(const Key('home-add-transaction')));
      await tester.enterText(find.byKey(const Key('tx-amount')), '20');
      await tap(tester, find.widgetWithText(ChoiceChip, 'Health'));
      await tap(tester, find.byKey(const Key('tx-save')));
      // The row is titled "Health" (no note); the subtitle is only the date.
      expect(find.textContaining('Health ·'), findsNothing);
    });
  });

  group('transfer screen', () {
    // The "from" chips come first, then the "to" chips.
    Finder chip(String wallet) => find.ancestor(
          of: find.textContaining(RegExp('^$wallet ·')),
          matching: find.byType(ChoiceChip),
        );

    Future<void> transfer(WidgetTester tester, String from, String to, String amount) async {
      await open(tester, Routes.transfer);
      await tap(tester, chip(from).first);
      await tap(tester, chip(to).last);
      await tester.enterText(field(t.amountEgp), amount);
      await tap(tester, find.text(t.save));
    }

    testWidgets('a transfer shows on Home without counting as money in or out', (tester) async {
      List<String?> card() => tester
          .widgetList<Text>(find.descendant(of: find.byType(Card).first, matching: find.byType(Text)))
          .map((w) => w.data)
          .toList();
      await open(tester);
      final before = card();

      GoRouter.of(tester.element(find.byType(HomeScreen))).push(Routes.transfer);
      await tester.pumpAndSettle();
      await tap(tester, chip('CIB Card').first);
      await tap(tester, chip('Cash').last);
      await tester.enterText(field(t.amountEgp), '400');
      await tap(tester, find.text(t.save));

      expect(find.text(t.transferBetween('CIB Card', 'Cash')), findsOneWidget);
      expect(card(), before); // total, income and expense are unchanged
    });

    testWidgets('moves money between two wallets', (tester) async {
      await transfer(tester, 'CIB Card', 'Cash', '400');
      expect(find.text(t.transferSaved), findsOneWidget);

      GoRouter.of(tester.element(find.byType(HomeScreen))).push(Routes.wallets);
      await tester.pumpAndSettle();
      expect(find.text(money(2000)), findsOneWidget);
      expect(find.text(money(1250)), findsOneWidget);
      expect(find.text(money(3550)), findsOneWidget); // total unchanged
    });

    testWidgets('rejects the same wallet twice', (tester) async {
      await transfer(tester, 'Cash', 'Cash', '10');
      expect(find.text(t.sameWalletError), findsOneWidget);
    });

    testWidgets('rejects more than the source wallet holds', (tester) async {
      await transfer(tester, 'Cash', 'CIB Card', '5000');
      expect(find.text(t.notEnoughMoney), findsOneWidget);
    });
  });

  group('small phones', () {
    // 320 px wide with 160% text: the case that used to overflow the home card.
    for (final route in <String?>[
      null,
      Routes.addTransaction,
      Routes.wallets,
      Routes.transfer,
      Routes.searchTransactions,
      Routes.recurring,
    ]) {
      testWidgets('${route ?? Routes.home} fits without overflow', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await open(tester, route, const Size(320, 568));
        expect(tester.takeException(), isNull);
      });
    }
  });
}
