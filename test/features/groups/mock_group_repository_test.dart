import 'package:fintrack/core/providers.dart';
import 'package:fintrack/features/groups/data/group_models.dart';
import 'package:fintrack/features/groups/data/mock_group_repository.dart';
import 'package:fintrack/features/groups/logic/debt_simplifier.dart';
import 'package:fintrack/features/groups/logic/group_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 20, 12);
  late MockGroupRepository repo;
  final me = MockGroupRepository.me.userId;

  setUp(() => repo = MockGroupRepository(clock: () => now));

  test('seed: the user is in both groups', () async {
    final groups = await repo.watchGroups().first;
    expect(groups.map((g) => g.name), containsAll(['Flat 12', 'Dahab trip']));
  });

  test('creating a group makes the user its first member', () async {
    final g = await repo.createGroup('  Study group ');
    expect(g.name, 'Study group');
    final members = await repo.watchMembers(g.id).first;
    expect(members.map((m) => m.userId), [me]);
  });

  test('add member by email: found, unknown, already in', () async {
    final g = await repo.createGroup('Test');
    final added = await repo.addMemberByEmail(g.id, ' Omar@FinTrack.app ');
    expect(added.name, 'Omar Khaled');
    await expectLater(repo.addMemberByEmail(g.id, 'nobody@x.com'),
        throwsA(isA<GroupFailure>().having((f) => f.code, 'code', GroupErrorCode.userNotFound)));
    await expectLater(repo.addMemberByEmail(g.id, 'omar@fintrack.app'),
        throwsA(isA<GroupFailure>().having((f) => f.code, 'code', GroupErrorCode.alreadyMember)));
  });

  test('only the creator can add members or delete', () async {
    await expectLater(repo.addMemberByEmail('grp-trip', 'nour@fintrack.app'),
        throwsA(isA<GroupFailure>().having((f) => f.code, 'code', GroupErrorCode.notAllowed)));
    await expectLater(repo.deleteGroup('grp-trip'), throwsA(isA<GroupFailure>()));
  });

  test('leaving a group removes it from the list', () async {
    await repo.leaveGroup('grp-trip');
    final groups = await repo.watchGroups().first;
    expect(groups.map((g) => g.id), isNot(contains('grp-trip')));
  });

  group('providers', () {
    ProviderContainer container() {
      final c = ProviderContainer(overrides: [
        useMocksProvider.overrideWithValue(true),
        groupRepositoryProvider.overrideWithValue(repo),
      ]);
      addTearDown(c.dispose);
      return c;
    }

    Future<T> settle<T>(ProviderContainer c, ProviderListenable<AsyncValue<T>> p) async {
      final sub = c.listen(p, (_, __) {});
      addTearDown(sub.close);
      for (var i = 0; i < 20 && !c.read(p).hasValue; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      return c.read(p).requireValue;
    }

    test('group detail: balances and simplified payments', () async {
      final d = (await settle(container(), groupDetailProvider('grp-flat')))!;
      expect(d.myBalance, 2900);
      expect(d.balances['u-omar'], -2020);
      expect(d.balances['u-nour'], -880);
      expect(d.payments, [
        Payment(from: 'u-omar', to: me, amount: 2020),
        Payment(from: 'u-nour', to: me, amount: 880),
      ]);
      expect(d.isCreator, isTrue);
    });

    test('a settled trip has no payments', () async {
      final d = (await settle(container(), groupDetailProvider('grp-trip')))!;
      expect(d.allSettled, isTrue);
      expect(d.isCreator, isFalse);
    });

    test('settling up updates the balances', () async {
      final c = container();
      await settle(c, groupDetailProvider('grp-flat'));
      await repo.addSettlement(Settlement(
          id: '', groupId: 'grp-flat', fromUser: 'u-omar', toUser: me, amount: 2020, settledAt: now));
      await Future<void>.delayed(Duration.zero);
      final d = c.read(groupDetailProvider('grp-flat')).requireValue!;
      expect(d.payments, [Payment(from: 'u-nour', to: me, amount: 880)]);
    });

    test('groups list shows my balance in each group', () async {
      final list = await settle(container(), groupSummariesProvider);
      final byId = {for (final s in list) s.group.id: s.myBalance};
      expect(byId['grp-flat'], 2900);
      expect(byId['grp-trip'], 0);
    });

    test('unknown group → null', () async {
      expect(await settle(container(), groupDetailProvider('nope')), isNull);
    });
  });
}
