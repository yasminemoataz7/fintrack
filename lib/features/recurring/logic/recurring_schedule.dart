import '../data/recurring_models.dart';

/// The date arithmetic of recurring rules. Dates are kept at midday so time
/// zone and daylight saving changes never move them to another day.

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

int _daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

/// The day of the month a monthly or yearly rule aims for.
///
/// The table has no column for it, and a rule for the 31st has to fall on
/// Feb 28 and then return to the 31st. So when the next date is the last day
/// of its month, [history] (dates of the transactions the rule already
/// created) tells whether it was meant to be a later day.
int anchorDay(RecurringRule rule, Iterable<DateTime> history) {
  final next = rule.nextRunAt;
  var day = next.day;
  if (day == _daysInMonth(next.year, next.month)) {
    for (final d in history) {
      if (d.day > day) day = d.day;
    }
  }
  return day;
}

/// The occurrence after [from].
DateTime nextOccurrence(DateTime from, RecurringFrequency frequency, int anchor) {
  DateTime inMonth(int year, int month) {
    final first = DateTime(year, month); // turns month 13 into January
    final last = _daysInMonth(first.year, first.month);
    return DateTime(first.year, first.month, anchor < last ? anchor : last, 12);
  }

  return switch (frequency) {
    RecurringFrequency.daily => DateTime(from.year, from.month, from.day + 1, 12),
    RecurringFrequency.weekly => DateTime(from.year, from.month, from.day + 7, 12),
    RecurringFrequency.monthly => inMonth(from.year, from.month + 1),
    RecurringFrequency.yearly => inMonth(from.year + 1, from.month),
  };
}
