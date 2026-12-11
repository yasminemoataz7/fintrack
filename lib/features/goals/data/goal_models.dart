/// Date without a time of day (local midnight). The database `date` columns
/// carry no time, so every date the app compares is cut down the same way.
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String _dateToJson(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime _dateFromJson(Object value) => dateOnly(DateTime.parse('$value'));

/// Mirrors the `goals` table.
class Goal {
  const Goal({
    required this.id,
    required this.name,
    required this.targetAmount,
    this.deadline,
    this.createdAt,
  });

  final String id;
  final String name;
  final double targetAmount;

  /// Optional. Date only.
  final DateTime? deadline;

  /// When the goal was created: the start of its saving schedule.
  final DateTime? createdAt;

  factory Goal.fromJson(Map<String, dynamic> j) => Goal(
        id: j['id'] as String,
        name: j['name'] as String,
        // numeric(12,2) can arrive as num or String
        targetAmount: double.parse('${j['target_amount']}'),
        deadline: j['deadline'] == null ? null : _dateFromJson(j['deadline']!),
        createdAt: j['created_at'] == null ? null : DateTime.parse('${j['created_at']}').toLocal(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'target_amount': targetAmount,
        'deadline': deadline == null ? null : _dateToJson(deadline!),
        if (createdAt != null) 'created_at': createdAt!.toUtc().toIso8601String(),
      };

  Goal copyWith({
    String? id,
    String? name,
    double? targetAmount,
    DateTime? deadline,
    bool clearDeadline = false,
    DateTime? createdAt,
  }) =>
      Goal(
        id: id ?? this.id,
        name: name ?? this.name,
        targetAmount: targetAmount ?? this.targetAmount,
        deadline: clearDeadline ? null : (deadline ?? this.deadline),
        createdAt: createdAt ?? this.createdAt,
      );
}

/// Mirrors the `goal_contributions` table: money put into one goal.
class GoalContribution {
  const GoalContribution({
    required this.id,
    required this.goalId,
    required this.amount,
    required this.date,
  });

  final String id;
  final String goalId;
  final double amount;

  /// Date only.
  final DateTime date;

  factory GoalContribution.fromJson(Map<String, dynamic> j) => GoalContribution(
        id: j['id'] as String,
        goalId: j['goal_id'] as String,
        amount: double.parse('${j['amount']}'),
        date: _dateFromJson(j['date']!),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'goal_id': goalId,
        'amount': amount,
        'date': _dateToJson(date),
      };

  GoalContribution copyWith({String? id}) =>
      GoalContribution(id: id ?? this.id, goalId: goalId, amount: amount, date: date);
}
