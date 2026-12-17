import 'package:fintrack/features/budgets/data/budget_models.dart';
import 'package:fintrack/features/budgets/logic/budget_calculator.dart';
import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/notifications/data/notification_settings.dart';
import 'package:fintrack/features/notifications/logic/notification_planner.dart';
import 'package:fintrack/features/recurring/data/recurring_models.dart';
import 'package:flutter_test/flutter_test.dart';

BudgetProgress progress(String id, double spent, {double limit = 100, DateTime? month}) =>
    BudgetProgress(
      budget: Budget(id: id, categoryId: id, month: month ?? DateTime(2026, 12), limitAmount: limit),
      spent: spent,
    );

const both = NotificationSettings(budgetAlert80: true, budgetAlert100: true);

RecurringRule bill(
  String id,
  DateTime next, {
  RecurringFrequency frequency = RecurringFrequency.monthly,
  EntryType type = EntryType.expense,
  bool active = true,
}) =>
    RecurringRule(
      id: id,
      walletId: 'w',
      type: type,
      amount: 100,
      frequency: frequency,
      nextRunAt: next,
      isActive: active,
    );

void main() {
  group('budgetNoticesToSend', () {
    final alerts = alertsFor([progress('warn', 85), progress('over', 120), progress('fine', 10)]);

    test('both switches on: a warning and an exceeded notice, most at-risk first', () {
      final n = budgetNoticesToSend(alerts: alerts, settings: both, alreadySent: {});
      expect(n.map((x) => (x.progress.budget.id, x.level)),
          [('over', BudgetAlertLevel.exceeded), ('warn', BudgetAlertLevel.warning)]);
    });

    test('everything off: nothing', () {
      expect(
        budgetNoticesToSend(alerts: alerts, settings: const NotificationSettings(), alreadySent: {}),
        isEmpty,
      );
    });

    test('only 80% on: the warning, and the exceeded budget as a warning too', () {
      final n = budgetNoticesToSend(
        alerts: alerts,
        settings: const NotificationSettings(budgetAlert80: true),
        alreadySent: {},
      );
      expect(n.map((x) => x.level), [BudgetAlertLevel.warning, BudgetAlertLevel.warning]);
    });

    test('only 100% on: the exceeded budget, not the warning', () {
      final n = budgetNoticesToSend(
        alerts: alerts,
        settings: const NotificationSettings(budgetAlert100: true),
        alreadySent: {},
      );
      expect(n.map((x) => x.progress.budget.id), ['over']);
      expect(n.single.level, BudgetAlertLevel.exceeded);
    });

    test('an alert already sent is skipped, a different level is not', () {
      final warn = budgetNoticesToSend(alerts: alerts, settings: both, alreadySent: {}).last;
      final n = budgetNoticesToSend(alerts: alerts, settings: both, alreadySent: {warn.key});
      expect(n.map((x) => x.progress.budget.id), ['over']);

      // 'warn' later passes 100%: that is a new alert.
      final later = alertsFor([progress('warn', 105)]);
      final again = budgetNoticesToSend(alerts: later, settings: both, alreadySent: {warn.key});
      expect(again.single.level, BudgetAlertLevel.exceeded);
    });

    test('the key is per budget, month and level (a new month alerts again)', () {
      final dec = budgetNoticesToSend(alerts: [progress('a', 90)], settings: both, alreadySent: {});
      final jan = budgetNoticesToSend(
        alerts: [progress('a', 90, month: DateTime(2027, 1))],
        settings: both,
        alreadySent: {dec.single.key},
      );
      expect(jan, hasLength(1));
      expect(jan.single.key, isNot(dec.single.key));
    });

    test('notification ids are stable and never clash with the allowance ids', () {
      final key = budgetNoticesToSend(alerts: [progress('a', 90)], settings: both, alreadySent: {})
          .single
          .key;
      expect(budgetNoticeId(key), budgetNoticeId(key));
      expect(budgetNoticeId(key), greaterThanOrEqualTo(100000));
    });
  });

  group('allowanceReminderTimes', () {
    test('the next allowance days at 9:00, a month apart', () {
      final t = allowanceReminderTimes(now: DateTime(2026, 12, 25, 12), allowanceDay: 1, count: 3);
      expect(t, [DateTime(2027, 1, 1, 9), DateTime(2027, 2, 1, 9), DateTime(2027, 3, 1, 9)]);
    });

    test("today counts while 9:00 hasn't passed", () {
      final t = allowanceReminderTimes(now: DateTime(2026, 12, 25, 8, 30), allowanceDay: 25, count: 2);
      expect(t, [DateTime(2026, 12, 25, 9), DateTime(2027, 1, 25, 9)]);
    });

    test('today is skipped once 9:00 has passed', () {
      final t = allowanceReminderTimes(now: DateTime(2026, 12, 25, 9, 1), allowanceDay: 25, count: 1);
      expect(t, [DateTime(2027, 1, 25, 9)]);
    });

    test('day 31 becomes the last day of short months (reuses nextAllowanceDate)', () {
      final t = allowanceReminderTimes(now: DateTime(2027, 1, 31, 12), allowanceDay: 31, count: 3);
      expect(t, [DateTime(2027, 2, 28, 9), DateTime(2027, 3, 31, 9), DateTime(2027, 4, 30, 9)]);
    });

    test('plans six months ahead by default and crosses a year end', () {
      final t = allowanceReminderTimes(now: DateTime(2026, 10, 20), allowanceDay: 15);
      expect(t, hasLength(allowanceRemindersAhead));
      expect(t.first, DateTime(2026, 11, 15, 9));
      expect(t.last, DateTime(2027, 4, 15, 9));
    });
  });

  group('NotificationSettings', () {
    test('everything is off by default (the student opts in)', () {
      const s = NotificationSettings();
      for (final t in NotificationToggle.values) {
        expect(s.valueOf(t), isFalse);
      }
      expect(s.budgetAlertsOn, isFalse);
    });

    test('withToggle changes only that switch', () {
      final s = const NotificationSettings().withToggle(NotificationToggle.allowanceReminder, true);
      expect(s.allowanceReminder, isTrue);
      expect(s.budgetAlert80 || s.budgetAlert100 || s.billReminders, isFalse);
      expect(s, const NotificationSettings(allowanceReminder: true));
    });
  });

  group('billReminderTimes', () {
    final now = DateTime(2026, 12, 25, 12);

    test('the day before each due date at 9:00, for the next 60 days, soonest first', () {
      final r = billReminderTimes(now: now, rules: [
        bill('rent', DateTime(2027, 1, 5, 12)),
        bill('gym', DateTime(2026, 12, 30, 12), frequency: RecurringFrequency.weekly),
      ]);
      expect(r.map((x) => '${x.rule.id} ${x.at}'), [
        'gym ${DateTime(2026, 12, 29, 9)}',
        'rent ${DateTime(2027, 1, 4, 9)}',
        'gym ${DateTime(2027, 1, 5, 9)}',
        'gym ${DateTime(2027, 1, 12, 9)}',
        'gym ${DateTime(2027, 1, 19, 9)}',
        'gym ${DateTime(2027, 1, 26, 9)}',
        'gym ${DateTime(2027, 2, 2, 9)}',
        'rent ${DateTime(2027, 2, 4, 9)}',
        'gym ${DateTime(2027, 2, 9, 9)}',
        'gym ${DateTime(2027, 2, 16, 9)}',
      ]);
      expect(r.every((x) => !x.onDueDay), isTrue);
    });

    test('due tomorrow but 9:00 today has passed: reminded on the due day instead', () {
      final r = billReminderTimes(now: now, rules: [bill('rent', DateTime(2026, 12, 26, 12))]);
      expect(r.first.at, DateTime(2026, 12, 26, 9));
      expect(r.first.onDueDay, isTrue);
    });

    test('due today after 9:00, or already overdue: no reminder for that date', () {
      final r = billReminderTimes(now: now, rules: [
        bill('today', DateTime(2026, 12, 25, 12)),
        bill('late', DateTime(2026, 12, 20, 12)),
      ]);
      // Only their later months are left.
      expect(r.map((x) => x.dueDate),
          [DateTime(2027, 1, 20, 12), DateTime(2027, 1, 25, 12), DateTime(2027, 2, 20, 12)]);
    });

    test('income, paused and daily rules are not bills', () {
      final r = billReminderTimes(now: now, rules: [
        bill('allowance', DateTime(2027, 1, 1, 12), type: EntryType.income),
        bill('paused', DateTime(2027, 1, 1, 12), active: false),
        bill('bus', DateTime(2026, 12, 27, 12), frequency: RecurringFrequency.daily),
      ]);
      expect(r, isEmpty);
    });

    test('a bill on the 31st lands on the last day of short months', () {
      final r = billReminderTimes(now: DateTime(2027, 1, 1), rules: [bill('x', DateTime(2027, 1, 31, 12))]);
      expect(r.map((x) => x.dueDate), [DateTime(2027, 1, 31, 12), DateTime(2027, 2, 28, 12)]);
    });

    test('never more than the cap', () {
      final r = billReminderTimes(
        now: now,
        rules: [
          for (var i = 0; i < 10; i++)
            bill('w$i', DateTime(2026, 12, 27, 12), frequency: RecurringFrequency.weekly),
        ],
      );
      expect(r, hasLength(billRemindersMax));
      expect(billRemindersMax + billReminderIdBase, lessThan(100000));
    });
  });
}
