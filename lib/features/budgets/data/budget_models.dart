/// First day of the month of [date], e.g. 2026-12-17 → 2026-12-01.
/// Budgets are always stored per month like this (see schema.sql §7).
DateTime monthOf(DateTime date) => DateTime(date.year, date.month);

/// Mirrors the `budgets` table. [categoryId] null = overall monthly budget.
class Budget {
  const Budget({
    required this.id,
    required this.month,
    required this.limitAmount,
    this.categoryId,
  });

  /// Empty when the budget is new; the repository then gives it an id.
  final String id;
  final String? categoryId;

  /// Always the first day of the month.
  final DateTime month;
  final double limitAmount;

  bool get isOverall => categoryId == null;

  factory Budget.fromJson(Map<String, dynamic> j) => Budget(
        id: j['id'] as String,
        categoryId: j['category_id'] as String?,
        month: monthOf(DateTime.parse(j['month'] as String)),
        // PostgREST may send numeric as a number or as text.
        limitAmount: double.parse('${j['limit_amount']}'),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'category_id': categoryId,
        'month': _isoDate(monthOf(month)),
        'limit_amount': limitAmount,
      };

  Budget copyWith({String? id, double? limitAmount}) => Budget(
        id: id ?? this.id,
        categoryId: categoryId,
        month: month,
        limitAmount: limitAmount ?? this.limitAmount,
      );
}

/// Thrown when saving a second budget for the same category and month
/// (the database has a unique index for this).
class DuplicateBudgetException implements Exception {
  const DuplicateBudgetException(this.categoryId, this.month);

  final String? categoryId;
  final DateTime month;

  @override
  String toString() => 'A budget for this category already exists this month.';
}

String _isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
