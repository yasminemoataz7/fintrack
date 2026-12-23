import 'group_models.dart';

/// CONTRACT (M4). Groups and split expenses. Online-only: groups are shared
/// between users, so they are read from and written to Supabase directly
/// (see README section 6). Screens use it through `groupRepositoryProvider`.
abstract class GroupRepository {
  /// The signed-in user's id.
  String get currentUserId;

  /// Groups the user belongs to; emits again after every change.
  Stream<List<Group>> watchGroups();

  /// Creates a group; the creator becomes its first member.
  Future<Group> createGroup(String name);

  /// Only the creator can rename or delete a group.
  Future<void> renameGroup(String groupId, String name);
  Future<void> deleteGroup(String groupId);

  Stream<List<GroupMember>> watchMembers(String groupId);

  /// Adds an existing FinTrack user by their sign-up email (creator only).
  /// Throws [GroupFailure] with [GroupErrorCode.userNotFound] or
  /// [GroupErrorCode.alreadyMember].
  Future<GroupMember> addMemberByEmail(String groupId, String email);

  /// The signed-in user leaves the group.
  Future<void> leaveGroup(String groupId);

  /// Expenses of one group with their splits, newest first.
  Stream<List<SharedExpense>> watchExpenses(String groupId);

  /// Saves the expense and its splits together (all or nothing).
  Future<SharedExpense> addExpense(SharedExpense expense);
  Future<void> deleteExpense(String expenseId);

  Stream<List<Settlement>> watchSettlements(String groupId);

  /// Records that [Settlement.fromUser] paid [Settlement.toUser].
  Future<Settlement> addSettlement(Settlement settlement);

  /// Undoes a recorded payment. Only the two people in it can.
  Future<void> deleteSettlement(String settlementId);

  /// Every expense and settlement of every group the user is in (used for
  /// the "you owe / you are owed" line on the groups list).
  Stream<List<SharedExpense>> watchAllExpenses();
  Stream<List<Settlement>> watchAllSettlements();
}
