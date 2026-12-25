// Date helpers for the allowance day (also useful for M3's safe-to-spend).

/// The next date the allowance arrives, strictly after [today].
/// If the month is shorter than [day] (e.g. day 31 in February), the last
/// day of that month is used.
///
/// in the onboarding when it says na2es kza days ala your next allownace
///
/// ///
DateTime nextAllowanceDate(DateTime today, int day) {
  final t = DateTime.utc(today.year, today.month, today.day); //clean copy of todays date

  DateTime inMonth(int year, int month) {
    final lastDay = DateTime.utc(year, month + 1, 0).day;
    return DateTime.utc(year, month, day > lastDay ? lastDay : day); //if the day is bigger than the months last day use the months last day
  }

  final thisMonth = inMonth(t.year, t.month);
  if (thisMonth.isAfter(t)) return thisMonth;  //lw month b3d the month i have written khlas
  return inMonth(t.year, t.month + 1);  //h return al month al b3deh
}

/// Whole days from [today] until [date].
int daysUntil(DateTime today, DateTime date) => DateTime.utc(date.year, date.month, date.day)
    .difference(DateTime.utc(today.year, today.month, today.day))  //b2mel minus ashan ashof na2es kam youm
    .inDays;
