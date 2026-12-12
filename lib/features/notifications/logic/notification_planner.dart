// What to notify and when, as plain functions (no Flutter, no Riverpod) so
// they are easy to unit-test.
import '../../auth/logic/allowance_dates.dart';
import '../../budgets/logic/budget_calculator.dart';
import '../data/notification_settings.dart';

/// The hour (device time) the allowance reminder arrives.
const allowanceReminderHour = 9;

/// How many allowance days are scheduled ahead. They are re-planned every
/// time the app opens, so this only has to cover a long gap between opens.
const allowanceRemindersAhead = 6;

/// Notification ids: allowance reminders use 1000…1005; budget alerts get a
/// number from [budgetNoticeId] (always ≥ [_budgetIdBase]), so they never clash.
const allowanceReminderIdBase = 1000;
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
