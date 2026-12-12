import '../../categories/data/category_models.dart';

enum RecurringFrequency { daily, weekly, monthly, yearly }

/// Mirrors the `recurring_rules` table: a template for a transaction that
/// repeats (rent, transport, subscriptions, allowance).
class RecurringRule {
  const RecurringRule({
    required this.id,
    required this.walletId,
    required this.type,
    required this.amount,
    required this.frequency,
    required this.nextRunAt,
    this.categoryId,
    this.note,
    this.merchant,
    this.isActive = true,
  });

  final String id;
  final String walletId;
  final String? categoryId;
  final EntryType type;
  final double amount;
  final String? note;
  final String? merchant;
  final RecurringFrequency frequency;

  /// When the next transaction is due. In the past only if it could not be
  /// created yet (app closed, or not enough money in the wallet).
  final DateTime nextRunAt;

  /// false = paused.
  final bool isActive;

  factory RecurringRule.fromJson(Map<String, dynamic> j) => RecurringRule(
        id: j['id'] as String,
        walletId: j['wallet_id'] as String,
        categoryId: j['category_id'] as String?,
        type: EntryType.values.byName(j['type'] as String),
        amount: (j['amount'] as num).toDouble(),
        note: j['note'] as String?,
        merchant: j['merchant'] as String?,
        frequency: RecurringFrequency.values.byName(j['frequency'] as String),
        nextRunAt: DateTime.parse(j['next_run_at'] as String).toLocal(),
        isActive: (j['is_active'] as bool?) ?? true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'wallet_id': walletId,
        'category_id': categoryId,
        'type': type.name,
        'amount': amount,
        'note': note,
        'merchant': merchant,
        'frequency': frequency.name,
        'next_run_at': nextRunAt.toUtc().toIso8601String(),
        'is_active': isActive,
      };

  RecurringRule copyWith({String? id, DateTime? nextRunAt, bool? isActive}) => RecurringRule(
        id: id ?? this.id,
        walletId: walletId,
        categoryId: categoryId,
        type: type,
        amount: amount,
        note: note,
        merchant: merchant,
        frequency: frequency,
        nextRunAt: nextRunAt ?? this.nextRunAt,
        isActive: isActive ?? this.isActive,
      );
}
