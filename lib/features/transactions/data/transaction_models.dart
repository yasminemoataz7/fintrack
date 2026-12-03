import '../../categories/data/category_models.dart';

/// Mirrors the `transactions` table. (Named AppTransaction to avoid clashing
/// with other "Transaction" classes.)
class AppTransaction {
  const AppTransaction({
    required this.id,
    required this.walletId,
    required this.type,
    required this.amount,
    required this.occurredAt,
    this.categoryId,
    this.note,
    this.merchant,
    this.receiptUrl,
    this.aiConfidence,
    this.recurringRuleId,
  });

  final String id;
  final String walletId;
  final String? categoryId;
  final EntryType type;
  final double amount;
  final String? note;
  final String? merchant;
  final DateTime occurredAt;
  final String? receiptUrl;
  final double? aiConfidence;
  final String? recurringRuleId;

  /// Positive for income, negative for expense — handy for sums.
  double get signedAmount => type == EntryType.income ? amount : -amount;

  factory AppTransaction.fromJson(Map<String, dynamic> j) => AppTransaction(
        id: j['id'] as String,
        walletId: j['wallet_id'] as String,
        categoryId: j['category_id'] as String?,
        type: EntryType.values.byName(j['type'] as String),
        amount: (j['amount'] as num).toDouble(),
        note: j['note'] as String?,
        merchant: j['merchant'] as String?,
        occurredAt: DateTime.parse(j['occurred_at'] as String).toLocal(),
        receiptUrl: j['receipt_url'] as String?,
        aiConfidence: (j['ai_confidence'] as num?)?.toDouble(),
        recurringRuleId: j['recurring_rule_id'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'wallet_id': walletId,
        'category_id': categoryId,
        'type': type.name,
        'amount': amount,
        'note': note,
        'merchant': merchant,
        'occurred_at': occurredAt.toUtc().toIso8601String(),
        'receipt_url': receiptUrl,
        'ai_confidence': aiConfidence,
        'recurring_rule_id': recurringRuleId,
      };
}

/// Search & filter options (M2's filter screen).
class TransactionFilter {
  const TransactionFilter({
    this.from,
    this.to,
    this.walletId,
    this.categoryId,
    this.type,
    this.minAmount,
    this.maxAmount,
    this.search,
  });

  final DateTime? from;
  final DateTime? to;
  final String? walletId;
  final String? categoryId;
  final EntryType? type;
  final double? minAmount;
  final double? maxAmount;

  /// Matches note or merchant.
  final String? search;

  bool matches(AppTransaction t) {
    if (from != null && t.occurredAt.isBefore(from!)) return false;
    if (to != null && !t.occurredAt.isBefore(to!)) return false;
    if (walletId != null && t.walletId != walletId) return false;
    if (categoryId != null && t.categoryId != categoryId) return false;
    if (type != null && t.type != type) return false;
    if (minAmount != null && t.amount < minAmount!) return false;
    if (maxAmount != null && t.amount > maxAmount!) return false;
    final q = search?.trim().toLowerCase();
    if (q != null && q.isNotEmpty) {
      final hay = '${t.note ?? ''} ${t.merchant ?? ''}'.toLowerCase();
      if (!hay.contains(q)) return false;
    }
    return true;
  }
}
