import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../data/group_models.dart';
import '../data/group_repository.dart';
import '../data/mock_group_repository.dart';
import '../data/supabase_group_repository.dart';
import 'debt_simplifier.dart';

/// "Now". Tests override it to pin today's date.
final groupClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Mock in mock mode / tests; otherwise Supabase (groups are online-only).
final groupRepositoryProvider = Provider<GroupRepository>((ref) {
  if (ref.watch(useMocksProvider)) return MockGroupRepository(clock: ref.watch(groupClockProvider));
  return SupabaseGroupRepository(ref.watch(supabaseClientProvider));
});

final groupsProvider = StreamProvider.autoDispose<List<Group>>(
  (ref) => ref.watch(groupRepositoryProvider).watchGroups(),
);

final groupMembersProvider = StreamProvider.autoDispose.family<List<GroupMember>, String>(
  (ref, groupId) => ref.watch(groupRepositoryProvider).watchMembers(groupId),
);

final groupExpensesProvider = StreamProvider.autoDispose.family<List<SharedExpense>, String>(
  (ref, groupId) => ref.watch(groupRepositoryProvider).watchExpenses(groupId),
);

final groupSettlementsProvider = StreamProvider.autoDispose.family<List<Settlement>, String>(
  (ref, groupId) => ref.watch(groupRepositoryProvider).watchSettlements(groupId),
);

final _allExpensesProvider = StreamProvider.autoDispose<List<SharedExpense>>(
  (ref) => ref.watch(groupRepositoryProvider).watchAllExpenses(),
);

final _allSettlementsProvider = StreamProvider.autoDispose<List<Settlement>>(
  (ref) => ref.watch(groupRepositoryProvider).watchAllSettlements(),
);

/// Loading if any input is loading; the first error if any failed.
AsyncValue<T>? _waitFor<T>(List<AsyncValue<Object?>> inputs) {
  for (final s in inputs) {
    if (s.hasError) return AsyncError(s.error!, s.stackTrace ?? StackTrace.current);
  }
  if (inputs.any((s) => !s.hasValue)) return const AsyncLoading();
  return null;
}

/// One row on the groups list: the group and the signed-in user's balance
/// in it (positive = others owe you).
class GroupSummary {
  const GroupSummary({required this.group, required this.myBalance});
  final Group group;
  final double myBalance;
}

final groupSummariesProvider = Provider.autoDispose<AsyncValue<List<GroupSummary>>>((ref) {
  final groups = ref.watch(groupsProvider);
  final expenses = ref.watch(_allExpensesProvider);
  final settlements = ref.watch(_allSettlementsProvider);
  final wait = _waitFor<List<GroupSummary>>([groups, expenses, settlements]);
  if (wait != null) return wait;

  final me = ref.watch(groupRepositoryProvider).currentUserId;
  return AsyncData([
    for (final g in groups.requireValue)
      GroupSummary(
        group: g,
        myBalance: (netBalances(
                  expenses: expenses.requireValue.where((e) => e.groupId == g.id),
                  settlements: settlements.requireValue.where((s) => s.groupId == g.id),
                )[me] ??
                0) /
            100,
      ),
  ]);
});

/// Everything the group detail screen shows.
class GroupDetail {
  const GroupDetail({
    required this.group,
    required this.members,
    required this.expenses,
    required this.settlements,
    required this.balances,
    required this.payments,
    required this.currentUserId,
  });

  final Group group;
  final List<GroupMember> members;
  final List<SharedExpense> expenses;
  final List<Settlement> settlements;

  /// Net balance per user in EGP (positive = is owed money).
  final Map<String, double> balances;

  /// Simplified "who pays whom" to settle everything.
  final List<Payment> payments;
  final String currentUserId;

  bool get isCreator => group.createdBy == currentUserId;
  double get myBalance => balances[currentUserId] ?? 0;
  bool get allSettled => payments.isEmpty;

  /// Display name for a user id; people who left the group still show.
  String nameOf(String userId) {
    for (final m in members) {
      if (m.userId == userId) return m.name;
    }
    return '—';
  }
}

/// Data(null) = no such group (deleted, left, or a bad link).
final groupDetailProvider = Provider.autoDispose.family<AsyncValue<GroupDetail?>, String>((ref, id) {
  final groups = ref.watch(groupsProvider);
  final members = ref.watch(groupMembersProvider(id));
  final expenses = ref.watch(groupExpensesProvider(id));
  final settlements = ref.watch(groupSettlementsProvider(id));
  final wait = _waitFor<GroupDetail?>([groups, members, expenses, settlements]);
  if (wait != null) return wait;

  final match = groups.requireValue.where((g) => g.id == id);
  if (match.isEmpty) return const AsyncData(null);

  final cents = netBalances(
    expenses: expenses.requireValue,
    settlements: settlements.requireValue,
    members: members.requireValue.map((m) => m.userId),
  );
  return AsyncData(GroupDetail(
    group: match.first,
    members: members.requireValue,
    expenses: expenses.requireValue,
    settlements: settlements.requireValue,
    balances: {for (final e in cents.entries) e.key: e.value / 100},
    payments: simplifyDebts(cents),
    currentUserId: ref.watch(groupRepositoryProvider).currentUserId,
  ));
});

/// Reloads after an error or on pull-to-refresh (also picks up changes
/// other members made, since groups are online-only).
void refreshGroups(WidgetRef ref, [String? groupId]) {
  ref.invalidate(groupsProvider);
  ref.invalidate(_allExpensesProvider);
  ref.invalidate(_allSettlementsProvider);
  if (groupId != null) {
    ref.invalidate(groupMembersProvider(groupId));
    ref.invalidate(groupExpensesProvider(groupId));
    ref.invalidate(groupSettlementsProvider(groupId));
  }
}
