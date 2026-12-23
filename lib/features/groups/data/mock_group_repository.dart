import '../../../core/data/in_memory_table.dart';
import '../../auth/data/mock_auth_service.dart';
import 'group_models.dart';
import 'group_repository.dart';

/// Fake FinTrack users that can be added to a group in mock mode
/// (type one of these emails in "Add member").
const mockDirectory = <GroupMember>[
  GroupMember(userId: 'u-omar', name: 'Omar Khaled', email: 'omar@fintrack.app'),
  GroupMember(userId: 'u-nour', name: 'Nour Hassan', email: 'nour@fintrack.app'),
  GroupMember(userId: 'u-youssef', name: 'Youssef Adel', email: 'youssef@fintrack.app'),
  GroupMember(userId: 'u-mariam', name: 'Mariam Samir', email: 'mariam@fintrack.app'),
  GroupMember(userId: 'u-salma', name: 'Salma Tarek', email: 'salma@fintrack.app'),
];

/// In-memory groups for mock mode and tests. The seed has a flat with three
/// expenses and one settlement, and a trip that is already settled.
class MockGroupRepository implements GroupRepository {
  MockGroupRepository({DateTime Function()? clock, bool seed = true})
      : _clock = clock ?? DateTime.now {
    if (seed) _seed();
  }

  final DateTime Function() _clock;
  final _groups = InMemoryTable<Group>();

  /// (groupId, member) pairs.
  final _members = InMemoryTable<(String, GroupMember)>();
  final _expenses = InMemoryTable<SharedExpense>();
  final _settlements = InMemoryTable<Settlement>();

  static final me = GroupMember(
    userId: MockAuthService.demoUser.id,
    name: MockAuthService.demoUser.fullName!,
    email: MockAuthService.demoUser.email,
  );

  @override
  String get currentUserId => me.userId;

  void _seed() {
    final now = _clock();
    DateTime daysAgo(int d) => now.subtract(Duration(days: d));
    final omar = mockDirectory[0], nour = mockDirectory[1], youssef = mockDirectory[2];

    _groups.insert(Group(id: 'grp-flat', name: 'Flat 12', createdBy: me.userId, createdAt: daysAgo(30)));
    _groups.insert(Group(id: 'grp-trip', name: 'Dahab trip', createdBy: omar.userId, createdAt: daysAgo(60)));
    for (final m in [me, omar, nour]) {
      _members.insert(('grp-flat', m));
    }
    for (final m in [omar, me, youssef]) {
      _members.insert(('grp-trip', m));
    }

    ExpenseSplit s(GroupMember m, double share, [double? pct]) =>
        ExpenseSplit(userId: m.userId, share: share, percentage: pct);

    // Flat: rent 6,000 equal; internet 450 exact; groceries 900 by %.
    _expenses.insert(SharedExpense(
      id: 'exp-rent',
      groupId: 'grp-flat',
      paidBy: me.userId,
      amount: 6000,
      description: 'Rent – December',
      splitType: SplitType.equal,
      occurredAt: daysAgo(10),
      createdBy: me.userId,
      splits: [s(me, 2000), s(omar, 2000), s(nour, 2000)],
    ));
    _expenses.insert(SharedExpense(
      id: 'exp-internet',
      groupId: 'grp-flat',
      paidBy: omar.userId,
      amount: 450,
      description: 'Internet',
      splitType: SplitType.exact,
      occurredAt: daysAgo(7),
      createdBy: omar.userId,
      splits: [s(me, 150), s(omar, 200), s(nour, 100)],
    ));
    _expenses.insert(SharedExpense(
      id: 'exp-groceries',
      groupId: 'grp-flat',
      paidBy: nour.userId,
      amount: 900,
      description: 'Groceries',
      splitType: SplitType.percentage,
      occurredAt: daysAgo(3),
      createdBy: nour.userId,
      splits: [s(me, 450, 50), s(omar, 270, 30), s(nour, 180, 20)],
    ));
    _settlements.insert(Settlement(
      id: 'set-1',
      groupId: 'grp-flat',
      fromUser: nour.userId,
      toUser: me.userId,
      amount: 500,
      settledAt: daysAgo(2),
    ));

    // Trip: one expense, fully paid back.
    _expenses.insert(SharedExpense(
      id: 'exp-bus',
      groupId: 'grp-trip',
      paidBy: omar.userId,
      amount: 1500,
      description: 'Bus tickets',
      splitType: SplitType.equal,
      occurredAt: daysAgo(55),
      createdBy: omar.userId,
      splits: [s(omar, 500), s(me, 500), s(youssef, 500)],
    ));
    _settlements.insert(Settlement(
        id: 'set-2', groupId: 'grp-trip', fromUser: me.userId, toUser: omar.userId, amount: 500, settledAt: daysAgo(50)));
    _settlements.insert(Settlement(
        id: 'set-3', groupId: 'grp-trip', fromUser: youssef.userId, toUser: omar.userId, amount: 500, settledAt: daysAgo(50)));
  }

  bool _isMember(String groupId, String userId) =>
      _members.rows.any((r) => r.$1 == groupId && r.$2.userId == userId);

  Group _group(String id) => _groups.rows.firstWhere((g) => g.id == id,
      orElse: () => throw const GroupFailure(GroupErrorCode.notAllowed));

  @override
  Stream<List<Group>> watchGroups() => _groups.watch().map((all) =>
      all.where((g) => _isMember(g.id, me.userId)).toList()
        ..sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0))));

  @override
  Future<Group> createGroup(String name) async {
    final group = Group(id: mockId('grp'), name: name.trim(), createdBy: me.userId, createdAt: _clock());
    _members.insert((group.id, me));
    _groups.insert(group);
    return group;
  }

  @override
  Future<void> renameGroup(String groupId, String name) async {
    final g = _group(groupId);
    if (g.createdBy != me.userId) throw const GroupFailure(GroupErrorCode.notAllowed);
    _groups.replaceWhere((x) => x.id == groupId, g.copyWith(name: name.trim()));
  }

  @override
  Future<void> deleteGroup(String groupId) async {
    if (_group(groupId).createdBy != me.userId) throw const GroupFailure(GroupErrorCode.notAllowed);
    _expenses.removeWhere((e) => e.groupId == groupId);
    _settlements.removeWhere((s) => s.groupId == groupId);
    _members.removeWhere((r) => r.$1 == groupId);
    _groups.removeWhere((g) => g.id == groupId);
  }

  @override
  Stream<List<GroupMember>> watchMembers(String groupId) => _members
      .watch()
      .map((rows) => [for (final r in rows) if (r.$1 == groupId) r.$2]);

  @override
  Future<GroupMember> addMemberByEmail(String groupId, String email) async {
    if (_group(groupId).createdBy != me.userId) throw const GroupFailure(GroupErrorCode.notAllowed);
    final wanted = email.trim().toLowerCase();
    final match = [me, ...mockDirectory].where((m) => m.email == wanted);
    if (match.isEmpty) throw const GroupFailure(GroupErrorCode.userNotFound);
    if (_isMember(groupId, match.first.userId)) {
      throw const GroupFailure(GroupErrorCode.alreadyMember);
    }
    _members.insert((groupId, match.first));
    return match.first;
  }

  @override
  Future<void> leaveGroup(String groupId) async {
    final g = _group(groupId);
    _members.removeWhere((r) => r.$1 == groupId && r.$2.userId == me.userId);
    _groups.replaceWhere((x) => x.id == groupId, g); // the list re-checks membership
  }

  List<SharedExpense> _sorted(List<SharedExpense> list) =>
      list..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));

  @override
  Stream<List<SharedExpense>> watchExpenses(String groupId) =>
      _expenses.watch().map((all) => _sorted(all.where((e) => e.groupId == groupId).toList()));

  @override
  Future<SharedExpense> addExpense(SharedExpense expense) async {
    if (!_isMember(expense.groupId, me.userId)) throw const GroupFailure(GroupErrorCode.notAllowed);
    final saved = expense.copyWith(id: mockId('exp'), createdBy: me.userId);
    _expenses.insert(saved);
    return saved;
  }

  @override
  Future<void> deleteExpense(String expenseId) async =>
      _expenses.removeWhere((e) => e.id == expenseId);

  @override
  Stream<List<Settlement>> watchSettlements(String groupId) => _settlements
      .watch()
      .map((all) => all.where((s) => s.groupId == groupId).toList()
        ..sort((a, b) => b.settledAt.compareTo(a.settledAt)));

  @override
  Future<Settlement> addSettlement(Settlement settlement) async {
    if (settlement.fromUser == settlement.toUser || settlement.amount <= 0) {
      throw ArgumentError('Invalid settlement');
    }
    final saved = settlement.copyWith(id: mockId('set'));
    _settlements.insert(saved);
    return saved;
  }

  @override
  Future<void> deleteSettlement(String settlementId) async {
    final involved = _settlements.rows
        .any((s) => s.id == settlementId && (s.fromUser == me.userId || s.toUser == me.userId));
    if (!involved) throw const GroupFailure(GroupErrorCode.notAllowed);
    _settlements.removeWhere((s) => s.id == settlementId);
  }

  @override
  Stream<List<SharedExpense>> watchAllExpenses() =>
      _expenses.watch().map((all) => all.where((e) => _isMember(e.groupId, me.userId)).toList());

  @override
  Stream<List<Settlement>> watchAllSettlements() =>
      _settlements.watch().map((all) => all.where((s) => _isMember(s.groupId, me.userId)).toList());
}
