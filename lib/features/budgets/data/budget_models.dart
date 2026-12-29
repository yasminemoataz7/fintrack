/// Budgets are always stored per month like this (see schema.sql §7).
/// byrg3 awl youm fel shahr (17 Dec -> 1 Dec)
DateTime monthOf(DateTime date) => DateTime(date.year, date.month);

/// Mirrors the `budgets` table. [categoryId] null = overall monthly budget.

// amlen el constructor required 3ashan lazm yeb2a 3ando id, month, w limitAmount.
class Budget {
  const Budget({
    required this.id,
    required this.month,
    required this.limitAmount,
    this.categoryId, //we de mesh required ashan el category mmkn tkon be null
  });

  /// Empty when the budget is new; the repository then gives it an id.
  /// final ashan el data can't be changed after creation
  final String id;
  final String? categoryId; // ? ashan it can be null 

  /// Always the first day of the month.
  final DateTime month;
  final double limitAmount;

  // ashan lw el categoryId null, da m3nah budget htkon lkol el msaryf
  bool get isOverall => categoryId == null;

  // bthwl el data ely gya mn el database le Budget object
  factory Budget.fromJson(Map<String, dynamic> j) => Budget( //dynamic ashan eltypes mokhtlfa we mmkn tkon null
        id: j['id'] as String,
        categoryId: j['category_id'] as String?,
        month: monthOf(DateTime.parse(j['month'] as String)), //parse byhwl string le date
        // PostgREST may send numeric as a number or as text.
        limitAmount: double.parse('${j['limit_amount']}'), //prase byhwl number le double
      );

  //bthwl el object le json 3ashan n7otha fel database
  Map<String, dynamic> toJson() => {
        'id': id,
        'category_id': categoryId,
        'month': _isoDate(monthOf(month)),
        'limit_amount': limitAmount,
      };

  ///de ashan lw 3ayz a3ml update le budget, b3ml copy we b3ml update
  ///ashan ana 3aml fo2 el budget final
  Budget copyWith({String? id, double? limitAmount}) => Budget(
        id: id ?? this.id,//?? we ashan lw ely ala el shmal null yakhod ely ala ymen
        categoryId: categoryId,
        month: month,
        limitAmount: limitAmount ?? this.limitAmount,
      );
}


/// Throw an error lma ykon fe budget mtkrra with same category and month,
///  ashan el database 3ndo unique index le da.
class DuplicateBudgetException implements Exception {
  const DuplicateBudgetException(this.categoryId, this.month);

  final String? categoryId;
  final DateTime month;

  // de ashan lw 3ayz a3ml print lel error
  @override
  String toString() => 'A budget for this category already exists this month.';
}

  //// Formats a date as YYYY-MM-DD for the database
String _isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
