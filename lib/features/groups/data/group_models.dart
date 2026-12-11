/// Models for groups and split expenses (M4). Mirror the Supabase tables
/// `groups`, `group_members`, `shared_expenses`, `expense_splits` and
/// `settlements`. Groups are online-only (shared between users), so they
/// are not part of the offline sync.
library;

/// Mirrors the `groups` table.
class Group {
  const Group({
    required this.id,
    required this.name,
    required this.createdBy,
    this.createdAt,
  });

  final String id;
  final String name;
  final String createdBy;
  final DateTime? createdAt;

  factory Group.fromJson(Map<String, dynamic> j) => Group(
        id: j['id'] as String,
        name: j['name'] as String,
        createdBy: j['created_by'] as String,
        createdAt: j['created_at'] == null ? null : DateTime.parse('${j['created_at']}').toLocal(),
      );

  Group copyWith({String? name}) =>
      Group(id: id, name: name ?? this.name, createdBy: createdBy, createdAt: createdAt);
}

/// A person in a group: `group_members` joined with their profile name.
class GroupMember {
  const GroupMember({required this.userId, required this.name, this.email});

  final String userId;

  /// Full name from `profiles` (falls back to the email or "Member").
  final String name;
  final String? email;
}

enum SplitType { equal, exact, percentage }

/// Mirrors `expense_splits`: how much one person owes for one expense.
class ExpenseSplit {
  const ExpenseSplit({required this.userId, required this.share, this.percentage});

  final String userId;

  /// Amount in EGP this person owes (always set, also for % splits).
  final double share;

  /// Only for percentage splits.
  final double? percentage;

  factory ExpenseSplit.fromJson(Map<String, dynamic> j) => ExpenseSplit(
        userId: j['user_id'] as String,
        share: double.parse('${j['share']}'),
        percentage: j['percentage'] == null ? null : double.parse('${j['percentage']}'),
      );

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'share': share,
        'percentage': percentage,
      };
}

/// Mirrors `shared_expenses` plus its splits.
class SharedExpense {
  const SharedExpense({
    required this.id,
    required this.groupId,
    required this.paidBy,
    required this.amount,
    required this.splitType,
    required this.occurredAt,
    required this.splits,
    this.description,
    this.createdBy,
  });

  final String id;
  final String groupId;
  final String paidBy;
  final double amount;
  final String? description;
  final SplitType splitType;
  final DateTime occurredAt;
  final List<ExpenseSplit> splits;
  final String? createdBy;

  factory SharedExpense.fromJson(Map<String, dynamic> j) => SharedExpense(
        id: j['id'] as String,
        groupId: j['group_id'] as String,
        paidBy: j['paid_by'] as String,
        amount: double.parse('${j['amount']}'),
        description: j['description'] as String?,
        splitType: SplitType.values.byName(j['split_type'] as String),
        occurredAt: DateTime.parse('${j['occurred_at']}').toLocal(),
        createdBy: j['created_by'] as String?,
        splits: [
          for (final s in (j['expense_splits'] as List? ?? const []))
            ExpenseSplit.fromJson(Map<String, dynamic>.from(s as Map)),
        ],
      );

  SharedExpense copyWith({String? id, String? createdBy}) => SharedExpense(
        id: id ?? this.id,
        groupId: groupId,
        paidBy: paidBy,
        amount: amount,
        description: description,
        splitType: splitType,
        occurredAt: occurredAt,
        splits: splits,
        createdBy: createdBy ?? this.createdBy,
      );
}

/// Mirrors `settlements`: [fromUser] paid [toUser] back.
class Settlement {
  const Settlement({
    required this.id,
    required this.groupId,
    required this.fromUser,
    required this.toUser,
    required this.amount,
    required this.settledAt,
  });

  final String id;
  final String groupId;
  final String fromUser;
  final String toUser;
  final double amount;
  final DateTime settledAt;

  factory Settlement.fromJson(Map<String, dynamic> j) => Settlement(
        id: j['id'] as String,
        groupId: j['group_id'] as String,
        fromUser: j['from_user'] as String,
        toUser: j['to_user'] as String,
        amount: double.parse('${j['amount']}'),
        settledAt: DateTime.parse('${j['settled_at']}').toLocal(),
      );

  Settlement copyWith({String? id}) => Settlement(
        id: id ?? this.id,
        groupId: groupId,
        fromUser: fromUser,
        toUser: toUser,
        amount: amount,
        settledAt: settledAt,
      );
}

/// Errors the group screens turn into friendly, translated messages.
enum GroupErrorCode { userNotFound, alreadyMember, notAllowed, offline, unknown }

class GroupFailure implements Exception {
  const GroupFailure(this.code);
  final GroupErrorCode code;
  @override
  String toString() => 'GroupFailure($code)';
}
