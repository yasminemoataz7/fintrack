// What to notify and when, as plain functions (no Flutter, no Riverpod) so
// they are easy to unit-test.
import '../../auth/logic/allowance_dates.dart';
import '../../budgets/logic/budget_calculator.dart';
import '../../categories/data/category_models.dart';
import '../../recurring/data/recurring_models.dart';
import '../../recurring/logic/recurring_schedule.dart';
import '../data/notification_settings.dart';

/// The hour (device time) the allowance reminder arrives.
const allowanceReminderHour = 9;

/// How many allowance days are scheduled ahead. They are re-planned every
/// time the app opens, so this only has to cover a long gap between opens.
const allowanceRemindersAhead = 6;

/// The hour (device time) bill reminders arrive.
const billReminderHour = 9;

/// How far ahead bill reminders are planned. Like the allowance reminders they
/// are re-planned every time the app opens or a recurring rule changes.
const billReminderHorizon = Duration(days: 60);

/// At most this many bill reminders are scheduled at once (iOS keeps only 64
/// pending notifications per app; the allowance reminders need some too).
const billRemindersMax = 30;

/// Settle-up reminders arrive once a week, on this day at this hour (device
/// time). A fixed day, not "a week from now", because they are re-planned every
/// time the app opens and would otherwise keep moving away.
const settleUpReminderWeekday = DateTime.saturday;
const settleUpReminderHour = 18;

/// How many weekly settle-up reminders are scheduled ahead.
const settleUpRemindersAhead = 4;

/// Notification ids: allowance reminders use 1000…1005; bill reminders use
/// 2000…2029; settle-up reminders use 3000…3003; budget alerts get a number from [budgetNoticeId] (always ≥
/// [_budgetIdBase]), so they never clash.
const allowanceReminderIdBase = 1000;
const billReminderIdBase = 2000;
const settleUpReminderIdBase = 3000;
const _budgetIdBase = 100000;

enum BudgetAlertLevel { warning, exceeded }

/// One budget alert that should be shown.
class BudgetNotice {
  const BudgetNotice({required this.progress, required this.level});

  final BudgetProgress progress;
  final BudgetAlertLevel level;

  /// Same budget + month + level = same key, so it is only shown once.
  String get key {
    final b = progress.budget;
    return '${b.id}:${b.month.year}-${b.month.month}:${level.name}';
  }
}

/// Stable id for a budget alert (the same alert always replaces itself).
int budgetNoticeId(String key) => _budgetIdBase + (key.hashCode & 0x3fffffff) % 900000000;

/// Which of the current [alerts] (from [alertsFor]) to notify about.
///
///  - 80% (warning) → only if that switch is on;
///  - 100% (exceeded) → only if that switch is on; if it's off but the 80%
///    switch is on, the student still hears about it as a warning, so a
///    big expense that jumps straight past 100% isn't silent;
///  - anything in [alreadySent] is skipped.
List<BudgetNotice> budgetNoticesToSend({
  required Iterable<BudgetProgress> alerts,
  required NotificationSettings settings,
  required Set<String> alreadySent,
}) {
  final out = <BudgetNotice>[];
  for (final p in alerts) {
    var level = p.status == BudgetStatus.exceeded ? BudgetAlertLevel.exceeded : BudgetAlertLevel.warning;
    if (level == BudgetAlertLevel.exceeded && !settings.budgetAlert100) {
      level = BudgetAlertLevel.warning;
    }
    final allowed =
        level == BudgetAlertLevel.exceeded ? settings.budgetAlert100 : settings.budgetAlert80;
    if (!allowed) continue;
    final notice = BudgetNotice(progress: p, level: level);
    if (!alreadySent.contains(notice.key)) out.add(notice);
  }
  return out;
}

/// The next [count] allowance days, at [allowanceReminderHour], that are still
/// ahead of [now]. Today counts if the reminder hour hasn't passed yet.
/// Reuses [nextAllowanceDate], so day 31 becomes the last day of short months.
List<DateTime> allowanceReminderTimes({
  required DateTime now,
  required int allowanceDay,
  int count = allowanceRemindersAhead,
}) {
  final times = <DateTime>[];
  // One day back, because nextAllowanceDate is strictly after its input.
  var from = DateTime(now.year, now.month, now.day - 1);
  while (times.length < count) {
    final d = nextAllowanceDate(from, allowanceDay);
    final at = DateTime(d.year, d.month, d.day, allowanceReminderHour);
    if (at.isAfter(now)) times.add(at);
    from = DateTime(d.year, d.month, d.day);
  }
  return times;
}

/// The next [count] settle-up reminder times still ahead of [now].
List<DateTime> settleUpReminderTimes({
  required DateTime now,
  int count = settleUpRemindersAhead,
}) {
  final daysUntil = (settleUpReminderWeekday - now.weekday) % 7;
  var first = DateTime(now.year, now.month, now.day + daysUntil, settleUpReminderHour);
  if (!first.isAfter(now)) {
    first = DateTime(first.year, first.month, first.day + 7, settleUpReminderHour);
  }
  return [
    for (var i = 0; i < count; i++)
      DateTime(first.year, first.month, first.day + 7 * i, settleUpReminderHour),
  ];
}

/// One bill reminder that should be scheduled.
class BillReminder {
  const BillReminder({required this.rule, required this.dueDate, required this.at});

  /// The recurring rule (M2) the bill comes from.
  final RecurringRule rule;

  /// The day the bill is due (midday, like M2's dates).
  final DateTime dueDate;

  /// When the reminder arrives: the day before at [billReminderHour], or the
  /// due day itself if that has already passed.
  final DateTime at;

  /// true = "due today", false = "due tomorrow".
  bool get onDueDay =>
      at.year == dueDate.year && at.month == dueDate.month && at.day == dueDate.day;

  @override
  bool operator ==(Object other) =>
      other is BillReminder && other.rule.id == rule.id && other.dueDate == dueDate && other.at == at;

  @override
  int get hashCode => Object.hash(rule.id, dueDate, at);

  @override
  String toString() => 'BillReminder(${rule.id}, due $dueDate, at $at)';
}

/// Which recurring rules count as bills: active expenses. Daily rules are
/// left out, because a reminder every single day would just be noise.
bool isBill(RecurringRule r) =>
    r.isActive && r.type == EntryType.expense && r.frequency != RecurringFrequency.daily;

/// The bill reminders to schedule, soonest first: one for every due date of
/// every bill within [billReminderHorizon] of [now], at most [max].
///
/// Each reminder comes the day before at [billReminderHour]. If that moment
/// has already passed but the due day's [billReminderHour] hasn't, it comes on
/// the due day instead. Due dates already in the past (a bill M2 couldn't pay
/// yet) get no reminder.
List<BillReminder> billReminderTimes({
  required DateTime now,
  required Iterable<RecurringRule> rules,
  int max = billRemindersMax,
}) {
  final until = now.add(billReminderHorizon);
  final out = <BillReminder>[];
  for (final rule in rules.where(isBill)) {
    // M2 keeps no "day of month" column; this rule's next date is the best guess.
    final anchor = anchorDay(rule, const []);
    var due = rule.nextRunAt;
    while (!due.isAfter(until)) {
      final dayBefore = DateTime(due.year, due.month, due.day - 1, billReminderHour);
      final onDay = DateTime(due.year, due.month, due.day, billReminderHour);
      final at = dayBefore.isAfter(now) ? dayBefore : (onDay.isAfter(now) ? onDay : null);
      if (at != null) out.add(BillReminder(rule: rule, dueDate: due, at: at));
      due = nextOccurrence(due, rule.frequency, anchor);
    }
  }
  out.sort((a, b) {
    final byTime = a.at.compareTo(b.at);
    return byTime != 0 ? byTime : a.rule.id.compareTo(b.rule.id);
  });
  return out.length > max ? out.sublist(0, max) : out;
}
