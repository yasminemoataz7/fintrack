/// What the student chose to do with one piece of extra income.
enum IncomeUse {
  /// Counted toward safe-to-spend (can be spent on anything).
  safeToSpend,

  /// Added to one category budget's limit for the income's month.
  category,
}

const _useToDb = {IncomeUse.safeToSpend: 'safe_to_spend', IncomeUse.category: 'category'};

/// Mirrors the `income_allocations` table (migration 007): one row per
/// extra-income transaction.
class IncomeAllocation {
  const IncomeAllocation({
    required this.id,
    required this.transactionId,
    required this.use,
    this.categoryId,
  });

  final String id;
  final String transactionId;
  final IncomeUse use;

  /// Set when [use] is [IncomeUse.category].
  final String? categoryId;

  /// False if the target category was deleted (category_id set to null):
  /// the income then counts as undecided and the student is asked again.
  bool get isUsable => use == IncomeUse.safeToSpend || categoryId != null;

  factory IncomeAllocation.fromJson(Map<String, dynamic> j) => IncomeAllocation(
        id: j['id'] as String,
        transactionId: j['transaction_id'] as String,
        use: _useToDb.entries.firstWhere((e) => e.value == j['target']).key,
        categoryId: j['category_id'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'transaction_id': transactionId,
        'target': _useToDb[use],
        'category_id': use == IncomeUse.category ? categoryId : null,
      };

  IncomeAllocation withId(String newId) =>
      IncomeAllocation(id: newId, transactionId: transactionId, use: use, categoryId: categoryId);
}

/// Thrown when a transaction already has a decision (use update instead).
class DuplicateAllocationException implements Exception {
  const DuplicateAllocationException(this.transactionId);
  final String transactionId;

  @override
  String toString() => 'Income $transactionId already has a decision';
}
