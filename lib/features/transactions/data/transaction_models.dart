import '../../categories/data/category_models.dart';
import '../../categories/logic/text_normalizer.dart';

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
    this.isAdjustment = false,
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

  /// A balance correction: it moves the wallet balance but is neither income
  /// nor spending, so totals leave it out.
  final bool isAdjustment;

  /// The same transaction with a receipt photo attached.
  AppTransaction withReceipt(String url) =>
      AppTransaction.fromJson({...toJson(), 'receipt_url': url});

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
        isAdjustment: j['is_adjustment'] as bool? ?? false,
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
        'is_adjustment': isAdjustment,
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

  /// Inclusive.
  final DateTime? from;

  /// Exclusive: for a whole last day, pass the start of the next day.
  final DateTime? to;
  final String? walletId;
  final String? categoryId;
  final EntryType? type;
  final double? minAmount;
  final double? maxAmount;

  /// Matches note or merchant, ignoring case and Arabic spelling variants
  /// (أ/ا, ة/ه, diacritics).
  final String? search;

  /// How many filters are on, not counting [search]. A date range or an
  /// amount range counts once.
  int get activeCount => [
        from != null || to != null,
        walletId != null,
        categoryId != null,
        type != null,
        minAmount != null || maxAmount != null,
      ].where((on) => on).length;

  /// Values are passed as functions so a filter can also be set back to null:
  /// `filter.copyWith(walletId: () => null)`.
  TransactionFilter copyWith({
    DateTime? Function()? from,
    DateTime? Function()? to,
    String? Function()? walletId,
    String? Function()? categoryId,
    EntryType? Function()? type,
    double? Function()? minAmount,
    double? Function()? maxAmount,
    String? Function()? search,
  }) =>
      TransactionFilter(
        from: from == null ? this.from : from(),
        to: to == null ? this.to : to(),
        walletId: walletId == null ? this.walletId : walletId(),
        categoryId: categoryId == null ? this.categoryId : categoryId(),
        type: type == null ? this.type : type(),
        minAmount: minAmount == null ? this.minAmount : minAmount(),
        maxAmount: maxAmount == null ? this.maxAmount : maxAmount(),
        search: search == null ? this.search : search(),
      );

  bool matches(AppTransaction t) {
    if (from != null && t.occurredAt.isBefore(from!)) return false;
    if (to != null && !t.occurredAt.isBefore(to!)) return false;
    if (walletId != null && t.walletId != walletId) return false;
    if (categoryId != null && t.categoryId != categoryId) return false;
    if (type != null && t.type != type) return false;
    if (minAmount != null && t.amount < minAmount!) return false;
    if (maxAmount != null && t.amount > maxAmount!) return false;
    final q = normalizeText(search ?? '');
    if (q.isNotEmpty) {
      final hay = normalizeText('${t.note ?? ''} ${t.merchant ?? ''}');
      if (!hay.contains(q)) return false;
    }
    return true;
  }
}
