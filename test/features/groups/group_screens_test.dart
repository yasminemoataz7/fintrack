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
      expect(find.text('Omar Khaled pays You'), findsOneWidget);
      expect(find.text('Nour Hassan pays You'), findsOneWidget);
    });

    testWidgets('settle up records a payment and updates balances', (tester) async {
      await pumpGroups(tester, at: Routes.groupDetail('grp-flat'));
      await tester.tap(byKey('tab-balances'));
      await tester.pumpAndSettle();

      await tester.tap(byKey('settle-u-nour-${MockGroupRepository.me.userId}'));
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

  group('add shared expense', () {
    Future<void> fillBasics(WidgetTester tester, String amount) async {
      await tester.enterText(byKey('expense-description'), 'Pizza');
      await tester.enterText(byKey('expense-amount'), amount);
      await tester.pumpAndSettle();
    }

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
      await tester.tap(byKey('settle-u-nour-${MockGroupRepository.me.userId}'));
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
