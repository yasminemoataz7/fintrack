import 'dart:io';

import 'package:fintrack/core/providers.dart';
import 'package:fintrack/core/router/routes.dart';
import 'package:fintrack/core/theme/app_theme.dart';
import 'package:fintrack/features/groups/data/group_models.dart';
import 'package:fintrack/features/groups/data/mock_group_repository.dart';
import 'package:fintrack/features/groups/logic/group_providers.dart';
import 'package:fintrack/features/groups/ui/add_shared_expense_screen.dart';
import 'package:fintrack/features/groups/ui/group_detail_screen.dart';
import 'package:fintrack/features/groups/ui/groups_screen.dart';
import 'package:fintrack/features/transactions/logic/transaction_providers.dart';
import 'package:fintrack/features/wallets/logic/wallet_providers.dart';
import 'package:fintrack/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

final now = DateTime(2026, 12, 20, 12);
Finder byKey(String k) => find.byKey(Key(k));

/// Groups that load, but every change fails as if the internet was lost.
class OfflineGroupRepository extends MockGroupRepository {
  OfflineGroupRepository({this.error = const SocketException('Failed host lookup')})
      : super(clock: () => now);

  final Object error;

  @override
  Stream<List<SharedExpense>> watchExpenses(String groupId) =>
      super.watchExpenses(groupId).map((all) => [...all, if (groupId == 'grp-flat') nourPaidForMe]);

  @override
  Future<Group> createGroup(String name) => Future.error(error);
  @override
  Future<void> renameGroup(String groupId, String name) => Future.error(error);
  @override
  Future<void> deleteGroup(String groupId) => Future.error(error);
  @override
  Future<void> leaveGroup(String groupId) => Future.error(error);
  @override
  Future<GroupMember> addMemberByEmail(String groupId, String email) => Future.error(error);
  @override
  Future<SharedExpense> addExpense(SharedExpense expense) => Future.error(error);
  @override
  Future<void> deleteExpense(String expenseId) => Future.error(error);
  @override
  Future<Settlement> addSettlement(Settlement settlement) => Future.error(error);
  @override
  Future<void> deleteSettlement(String settlementId) => Future.error(error);
}

/// Something Nour paid for me, so that in the flat I owe her EGP 880.
final nourPaidForMe = SharedExpense(
  id: 'exp-nour',
  groupId: 'grp-flat',
  paidBy: 'u-nour',
  amount: 3780,
  description: 'Laptop repair',
  splitType: SplitType.exact,
  occurredAt: now,
  createdBy: 'u-nour',
  splits: [ExpenseSplit(userId: MockGroupRepository.me.userId, share: 3780)],
);

/// The flat group, where I owe Nour.
class OwingRepository extends MockGroupRepository {
  OwingRepository() : super(clock: () => now);

  @override
  Stream<List<SharedExpense>> watchExpenses(String groupId) =>
      super.watchExpenses(groupId).map((all) => [...all, if (groupId == 'grp-flat') nourPaidForMe]);
}

Future<MockGroupRepository> pumpGroups(
  WidgetTester tester, {
  String at = Routes.groups,
  Locale locale = const Locale('en'),
  MockGroupRepository? repo,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(400, 1400) * 3;
  addTearDown(tester.view.reset);

  final r = repo ?? MockGroupRepository(clock: () => now);
  final router = GoRouter(initialLocation: at, routes: [
    GoRoute(
      path: Routes.groups,
      builder: (_, __) => const GroupsScreen(),
      routes: [
        GoRoute(
          path: ':groupId',
          builder: (_, s) => GroupDetailScreen(groupId: s.pathParameters['groupId']!),
          routes: [
            GoRoute(
              path: 'add-expense',
              builder: (_, s) => AddSharedExpenseScreen(groupId: s.pathParameters['groupId']!),
            ),
          ],
        ),
      ],
    ),
  ]);
  addTearDown(router.dispose);

  await tester.pumpWidget(ProviderScope(
    overrides: [
      useMocksProvider.overrideWithValue(true),
      groupClockProvider.overrideWithValue(() => now),
      groupRepositoryProvider.overrideWithValue(r),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      theme: AppTheme.light,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    ),
  ));
  await tester.pumpAndSettle();
  return r;
}

void main() {
  group('groups list', () {
    testWidgets('shows each group with my balance', (tester) async {
      await pumpGroups(tester);
      expect(byKey('group-tile-grp-flat'), findsOneWidget);
      expect(find.text('You are owed EGP 2,900.00'), findsOneWidget);
      expect(find.text('Settled up'), findsOneWidget); // the trip
    });

    testWidgets('create a group: name is required, then it opens', (tester) async {
      await pumpGroups(tester);
      await tester.tap(byKey('groups-fab'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('group-name-save'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a group name'), findsOneWidget);

      await tester.enterText(byKey('group-name'), 'Study trip');
      await tester.tap(byKey('group-name-save'));
      await tester.pumpAndSettle();
      expect(find.text('Study trip'), findsOneWidget); // detail app bar
      expect(byKey('expenses-empty'), findsOneWidget);
    });

    testWidgets('empty state', (tester) async {
      await pumpGroups(tester, repo: MockGroupRepository(clock: () => now, seed: false));
      expect(byKey('groups-empty'), findsOneWidget);
    });

    testWidgets('renders in Arabic', (tester) async {
      await pumpGroups(tester, locale: const Locale('ar'));
      expect(find.text('المجموعات'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });

  group('group detail', () {
    testWidgets('expenses, balances and suggested payments', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-flat'));
      expect(find.text('Rent – December'), findsOneWidget);
      expect(byKey('my-balance'), findsOneWidget);

      await tester.tap(byKey('tab-balances'));
      await tester.pumpAndSettle();
      expect(find.text('2 payments settle everything'), findsOneWidget);
      expect(find.text('Omar Khaled pays you'), findsOneWidget);
      expect(find.text('Nour Hassan pays you'), findsOneWidget);
    });

    testWidgets('settle up records a payment and updates balances', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-flat'), repo: OwingRepository());
      await tester.tap(byKey('tab-balances'));
      await tester.pumpAndSettle();

      await tester.tap(byKey('settle-${MockGroupRepository.me.userId}-u-nour'));
      await tester.pumpAndSettle();
      // can't record more than is owed
      await tester.enterText(byKey('settle-amount'), '1000');
      await tester.tap(byKey('settle-save'));
      await tester.pumpAndSettle();
      expect(find.text("Can't be more than EGP 880.00"), findsOneWidget);

      await tester.enterText(byKey('settle-amount'), '880');
      await tester.tap(byKey('settle-save'));
      await tester.pumpAndSettle();
      expect(find.text('1 payment settles everything'), findsOneWidget);
    });

    testWidgets('members tab shows the creator', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-flat'));
      await tester.tap(byKey('tab-members'));
      await tester.pumpAndSettle();
      expect(find.text('Creator'), findsOneWidget);
      expect(find.text('Omar Khaled'), findsOneWidget);
    });

    testWidgets('add member by email', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-flat'));
      await tester.tap(byKey('group-add-member'));
      await tester.pumpAndSettle();

      await tester.enterText(byKey('member-email'), 'ghost@nowhere.com');
      await tester.tap(byKey('member-add'));
      await tester.pumpAndSettle();
      expect(find.text('No FinTrack user has this email.'), findsOneWidget);

      await tester.enterText(byKey('member-email'), 'salma@fintrack.app');
      await tester.tap(byKey('member-add'));
      await tester.pumpAndSettle();
      expect(find.text('Salma Tarek was added'), findsOneWidget);
    });

    testWidgets('a member who is not the creator can leave only when settled', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-trip'));
      expect(byKey('group-add-member'), findsNothing);
      await tester.tap(byKey('group-menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leave group'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('leave-confirm'));
      await tester.pumpAndSettle();
      expect(byKey('group-tile-grp-trip'), findsNothing);
    });
  });

  group('wording and corrections', () {
    Future<void> openBalances(WidgetTester tester) async {
      await tester.tap(byKey('tab-balances'));
      await tester.pumpAndSettle();
    }

    testWidgets('"you" fits the sentence', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-flat'));
      expect(find.textContaining('You paid · '), findsOneWidget); // the rent
      await openBalances(tester);
      expect(find.text('Nour Hassan paid you'), findsOneWidget);
      expect(find.text('get back EGP 2,900.00'), findsOneWidget);
      expect(find.textContaining('pays You'), findsNothing);
    });

    testWidgets('"you" fits the sentence in Arabic', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-flat'), locale: const Locale('ar'));
      expect(find.textContaining('دفعت · '), findsOneWidget);
      await openBalances(tester);
      expect(find.text('Omar Khaled يدفع لك'), findsOneWidget);
      expect(find.textContaining('لـ أنت'), findsNothing);
    });

    testWidgets('when I paid, it says who I paid', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-trip'));
      await openBalances(tester);
      expect(find.text('You paid Omar Khaled'), findsOneWidget);
    });

    testWidgets('expense details show who paid and when', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-flat'));
      await tester.tap(byKey('expense-tile-exp-internet'));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(byKey('expense-paid-line')).data, 'Omar Khaled paid · Dec 13, 2026');
    });

    testWidgets('deleting a payment brings the debt back', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-flat'));
      await openBalances(tester);
      await tester.tap(byKey('settlement-delete-set-1'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this payment?'), findsOneWidget);
      await tester.tap(byKey('payment-delete-confirm'));
      await tester.pumpAndSettle();
      expect(byKey('settlement-set-1'), findsNothing);
      expect(find.text('get back EGP 3,400.00'), findsOneWidget); // 2,900 + 500
    });

    testWidgets('only the person who owes can mark a payment as paid', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-flat'));
      await openBalances(tester);
      expect(find.text('Nour Hassan pays you'), findsOneWidget);
      expect(find.text('Mark paid'), findsNothing); // both of them pay me
      expect(find.text('Nour Hassan marks it when they pay'), findsOneWidget);
    });

    testWidgets('money I received can go into my wallet once, and deleting undoes it', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-flat'));
      await openBalances(tester);
      final container = ProviderScope.containerOf(tester.element(find.byType(GroupDetailScreen)));
      Future<double> cash() async =>
          (await container.read(walletRepositoryProvider).getWallets()).firstWhere((w) => w.id == 'w-cash').balance;
      expect(await cash(), 850);

      await tester.tap(find.text('Add to my wallet')); // Nour paid me 500
      await tester.pumpAndSettle();
      await tester.tap(byKey('settle-wallet-w-cash'));
      await tester.tap(byKey('wallet-save'));
      await tester.pumpAndSettle();
      expect(await cash(), 1350);
      expect(find.text('Your wallet is updated'), findsOneWidget);
      expect(find.text('Add to my wallet'), findsNothing); // not twice

      await tester.tap(byKey('settlement-delete-set-1'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('payment-delete-confirm'));
      await tester.pumpAndSettle();
      expect(await cash(), 850);
    });

    testWidgets('a payment that is not in my wallet leaves it alone when deleted', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-flat'));
      await openBalances(tester);
      final container = ProviderScope.containerOf(tester.element(find.byType(GroupDetailScreen)));
      final before = (await container.read(transactionRepositoryProvider).list()).length;
      await tester.tap(byKey('settlement-delete-set-1'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('payment-delete-confirm'));
      await tester.pumpAndSettle();
      expect((await container.read(transactionRepositoryProvider).list()).length, before);
    });

    testWidgets("someone else's payment has no delete button", (tester) async {
      final repo = await pumpGroups(tester, at: Routes.groupDetail('grp-trip'));
      await openBalances(tester);
      expect(byKey('settlement-set-3'), findsOneWidget);
      expect(byKey('settlement-delete-set-3'), findsNothing);
      await expectLater(repo.deleteSettlement('set-3'), throwsA(isA<GroupFailure>()));
    });

    testWidgets('deleting a group mentions open debts', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-flat'));
      await tester.tap(byKey('group-menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete group'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Some members still owe money.'), findsOneWidget);
    });

    testWidgets('payment sheet says when the wallet does not change', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-flat'), repo: OwingRepository());
      await openBalances(tester);
      await tester.tap(byKey('settle-${MockGroupRepository.me.userId}-u-nour'));
      await tester.pumpAndSettle();
      expect(byKey('settle-wallet-note'), findsNothing);
      await tester.tap(byKey('pay-from-wallet'));
      await tester.pumpAndSettle();
      expect(byKey('settle-wallet-note'), findsOneWidget);
      expect(find.text('Amount (EGP)'), findsOneWidget);
    });

    testWidgets('a new group suggests adding friends first', (tester) async {
      final repo = MockGroupRepository(clock: () => now, seed: false);
      final g = await repo.createGroup('Study trip');
      await pumpGroups(tester, at: Routes.groupDetail(g.id), repo: repo);
      expect(byKey('my-balance'), findsNothing);
      await tester.tap(byKey('empty-add-member'));
      await tester.pumpAndSettle();
      expect(byKey('member-email'), findsOneWidget);
    });
  });

  group('add shared expense', () {
    testWidgets('after saving, the message leaves the add button free', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-flat'));
      final button = byKey('group-add-expense');
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(byKey('pay-from-wallet'), findsOneWidget);
      await tester.enterText(byKey('expense-description'), 'Pizza');
      await tester.enterText(byKey('expense-amount'), '300');
      expect(find.text('Description'), findsOneWidget); // label stays while typing
      await tester.tap(byKey('expense-save'));
      await tester.pumpAndSettle();
      final message = find.text('Expense added');
      expect(message, findsOneWidget);
      expect(tester.getBottomLeft(message).dy, lessThan(tester.getTopLeft(button).dy));
    });

    Future<void> fillBasics(WidgetTester tester, String amount) async {
      await tester.enterText(byKey('expense-description'), 'Pizza');
      await tester.enterText(byKey('expense-amount'), amount);
      await tester.pumpAndSettle();
    }

    Future<double> cashOf(WidgetTester tester) async {
      final container = ProviderScope.containerOf(tester.element(find.byType(Navigator).first));
      return (await container.read(walletRepositoryProvider).getWallets()).firstWhere((w) => w.id == 'w-cash').balance;
    }

    Future<void> save(WidgetTester tester) async {
      await tester.ensureVisible(byKey('expense-save'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('expense-save'));
      await tester.pumpAndSettle();
    }

    testWidgets('what I paid leaves my wallet, and deleting the expense puts it back', (tester) async {
      final repo = await pumpGroups(tester, at: Routes.groupDetail('grp-flat'));
      await tester.tap(byKey('group-add-expense'));
      await tester.pumpAndSettle();
      await fillBasics(tester, '300');
      await save(tester);
      expect(await cashOf(tester), 550); // 850 - all 300, not only my share

      final id = (await repo.watchExpenses('grp-flat').first).firstWhere((e) => e.description == 'Pizza').id;
      await tester.ensureVisible(byKey('expense-delete-$id'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('expense-delete-$id'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('expense-delete-confirm'));
      await tester.pumpAndSettle();
      expect(await cashOf(tester), 850);
    });

    testWidgets('a wallet can be left out, and added later from the expense', (tester) async {
      final repo = await pumpGroups(tester, at: Routes.groupDetail('grp-flat'));
      await tester.tap(byKey('group-add-expense'));
      await tester.pumpAndSettle();
      await fillBasics(tester, '300');
      await tester.ensureVisible(byKey('pay-from-wallet'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('pay-from-wallet'));
      await tester.pumpAndSettle();
      await save(tester);
      expect(await cashOf(tester), 850);

      final id = (await repo.watchExpenses('grp-flat').first).firstWhere((e) => e.description == 'Pizza').id;
      await tester.tap(byKey('expense-tile-$id'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Take it from my wallet'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('wallet-save'));
      await tester.pumpAndSettle();
      expect(await cashOf(tester), 550);
      await tester.tap(byKey('expense-tile-$id'));
      await tester.pumpAndSettle();
      expect(find.text('Take it from my wallet'), findsNothing); // not twice
    });

    testWidgets("a friend paid: my wallet isn't offered or changed", (tester) async {
      await pumpGroups(tester, at: Routes.addSharedExpense('grp-flat'));
      await fillBasics(tester, '300');
      await tester.tap(byKey('expense-paid-by'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Omar Khaled').last);
      await tester.pumpAndSettle();
      expect(byKey('pay-from-wallet'), findsNothing);
      await save(tester);
      expect(await cashOf(tester), 850);
    });

    testWidgets('not enough money in any wallet: the expense is not saved', (tester) async {
      final repo = await pumpGroups(tester, at: Routes.addSharedExpense('grp-flat'));
      await fillBasics(tester, '99999');
      await save(tester);
      expect(find.text('Not enough money in this wallet'), findsOneWidget);
      expect((await repo.watchExpenses('grp-flat').first).where((e) => e.description == 'Pizza'), isEmpty);
    });

    testWidgets('equal split shows each share and saves', (tester) async {
      final repo = await pumpGroups(tester, at: Routes.addSharedExpense('grp-flat'));
      await fillBasics(tester, '300');
      expect(find.text('EGP 100.00 each'), findsOneWidget);
      await tester.tap(byKey('expense-save'));
      await tester.pumpAndSettle();

      final saved = (await repo.watchExpenses('grp-flat').first).firstWhere((e) => e.description == 'Pizza');
      expect(saved.splits.map((s) => s.share), [100, 100, 100]);
    });

    testWidgets('description and amount are required', (tester) async {
      await pumpGroups(tester, at: Routes.addSharedExpense('grp-flat'));
      await tester.tap(byKey('expense-save'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a description'), findsOneWidget);
      expect(find.text('Enter an amount above 0 with up to 2 decimals'), findsOneWidget);
    });

    testWidgets('exact amounts must add up to the total', (tester) async {
      await pumpGroups(tester, at: Routes.addSharedExpense('grp-flat'));
      await fillBasics(tester, '300');
      await tester.tap(byKey('split-exact'));
      await tester.pumpAndSettle();
      await tester.enterText(byKey('split-value-${MockGroupRepository.me.userId}'), '100');
      await tester.enterText(byKey('split-value-u-omar'), '150');
      await tester.pumpAndSettle();
      expect(find.text('EGP 50.00 left to assign'), findsOneWidget);

      await tester.tap(byKey('expense-save'));
      await tester.pumpAndSettle();
      expect(find.text('The amounts must add up to the total.'), findsOneWidget);
    });

    testWidgets('percentages must add up to 100%', (tester) async {
      final repo = await pumpGroups(tester, at: Routes.addSharedExpense('grp-flat'));
      await fillBasics(tester, '200');
      await tester.tap(byKey('split-percent'));
      await tester.pumpAndSettle();
      await tester.enterText(byKey('split-value-${MockGroupRepository.me.userId}'), '60');
      await tester.enterText(byKey('split-value-u-omar'), '50');
      await tester.pumpAndSettle();
      expect(find.text('10% too much'), findsOneWidget);
      await tester.tap(byKey('expense-save'));
      await tester.pumpAndSettle();
      expect(find.text('The percentages must add up to 100%.'), findsOneWidget);

      await tester.enterText(byKey('split-value-u-omar'), '40');
      await tester.pumpAndSettle();
      expect(find.text('Everything is assigned'), findsOneWidget);
      await tester.tap(byKey('expense-save'));
      await tester.pumpAndSettle();
      final saved = (await repo.watchExpenses('grp-flat').first).firstWhere((e) => e.description == 'Pizza');
      expect(saved.splits.map((s) => s.share), [120, 80]);
    });
  });

  group('without internet', () {
    const offline = 'No internet connection. Groups need to be online.';
    const offlineArabic = 'لا يوجد اتصال بالإنترنت. المجموعات تحتاج إلى الإنترنت.';

    Future<void> saveExpense(WidgetTester tester) async {
      await tester.enterText(byKey('expense-description'), 'Pizza');
      await tester.enterText(byKey('expense-amount'), '300');
      await tester.pumpAndSettle();
      await tester.tap(byKey('expense-save'));
      await tester.pumpAndSettle();
    }

    testWidgets('add expense: friendly message, the form keeps what was typed', (tester) async {
      await pumpGroups(tester, at: Routes.addSharedExpense('grp-flat'), repo: OfflineGroupRepository());
      await saveExpense(tester);
      expect(find.text(offline), findsOneWidget);
      expect(find.textContaining('SocketException'), findsNothing);
      expect(find.text('Pizza'), findsOneWidget);
      // Save works again, so the user can retry.
      expect(tester.widget<FilledButton>(byKey('expense-save')).onPressed, isNotNull);
    });

    testWidgets('add expense: the repository offline failure, in Arabic', (tester) async {
      await pumpGroups(tester,
          at: Routes.addSharedExpense('grp-flat'),
          locale: const Locale('ar'),
          repo: OfflineGroupRepository(error: const GroupFailure(GroupErrorCode.offline)));
      await saveExpense(tester);
      expect(find.text(offlineArabic), findsOneWidget);
    });

    testWidgets('create group', (tester) async {
      await pumpGroups(tester, repo: OfflineGroupRepository());
      await tester.tap(byKey('groups-fab'));
      await tester.pumpAndSettle();
      await tester.enterText(byKey('group-name'), 'Study trip');
      await tester.tap(byKey('group-name-save'));
      await tester.pumpAndSettle();
      expect(find.text(offline), findsOneWidget);
    });

    testWidgets('add member', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-flat'), repo: OfflineGroupRepository());
      await tester.tap(byKey('group-add-member'));
      await tester.pumpAndSettle();
      await tester.enterText(byKey('member-email'), 'salma@fintrack.app');
      await tester.tap(byKey('member-add'));
      await tester.pumpAndSettle();
      expect(find.text(offline), findsOneWidget);
    });

    testWidgets('settle up', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-flat'), repo: OfflineGroupRepository());
      await tester.tap(byKey('tab-balances'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('settle-${MockGroupRepository.me.userId}-u-nour'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('settle-save'));
      await tester.pumpAndSettle();
      expect(find.text(offline), findsOneWidget);
    });

    testWidgets('rename group', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-flat'), repo: OfflineGroupRepository());
      await tester.tap(byKey('group-menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rename group'));
      await tester.pumpAndSettle();
      await tester.enterText(byKey('group-name'), 'Flat 14');
      await tester.tap(byKey('group-name-save'));
      await tester.pumpAndSettle();
      expect(find.text(offline), findsOneWidget);
      expect(find.text('Flat 12'), findsOneWidget);
    });

    testWidgets('delete group', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-flat'), repo: OfflineGroupRepository());
      await tester.tap(byKey('group-menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete group'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('group-delete-confirm'));
      await tester.pumpAndSettle();
      expect(find.text(offline), findsOneWidget);
      expect(find.text('Flat 12'), findsOneWidget); // still on the group
    });

    testWidgets('leave group', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-trip'), repo: OfflineGroupRepository());
      await tester.tap(byKey('group-menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leave group'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('leave-confirm'));
      await tester.pumpAndSettle();
      expect(find.text(offline), findsOneWidget);
    });

    testWidgets('delete payment', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-flat'), repo: OfflineGroupRepository());
      await tester.tap(byKey('tab-balances'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('settlement-delete-set-1'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('payment-delete-confirm'));
      await tester.pumpAndSettle();
      expect(find.text(offline), findsOneWidget);
      expect(byKey('settlement-set-1'), findsOneWidget);
    });

    testWidgets('delete expense', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-flat'), repo: OfflineGroupRepository());
      await tester.tap(byKey('expense-delete-exp-rent'));
      await tester.pumpAndSettle();
      await tester.tap(byKey('expense-delete-confirm'));
      await tester.pumpAndSettle();
      expect(find.text(offline), findsOneWidget);
      expect(byKey('expense-tile-exp-rent'), findsOneWidget);
    });
  });
}
