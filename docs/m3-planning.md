# Budgets, goals and notifications (Member 3)

This page explains the rules behind safe-to-spend, budget alerts, savings
goals and reminders. Every example uses numbers from the tests, so it can be
checked by running them.

The rules are plain Dart functions. They have no Flutter, storage or clock
inside: "now" is passed in, so the tests can pin the date.

| Rule | Code (`lib/features/`) | Tests (`test/features/`) |
| --- | --- | --- |
| Safe-to-spend, budget alerts | `budgets/logic/budget_calculator.dart` | `budgets/budget_calculator_test.dart` |
| Savings goals | `goals/logic/goal_calculator.dart` | `goals/goal_calculator_test.dart` |
| What to notify and when | `notifications/logic/notification_planner.dart` | `notifications/notification_planner_test.dart` |

## Safe-to-spend

How much the student can spend per day until the next allowance.

```
available = allowance + extra income counted toward safe-to-spend
            - (spent - spending covered by income put toward a budget)
per day   = max(available - upcoming bills, 0) / days left
```

- **Period:** from the last allowance day until now. Older and future expenses
  are not counted.
- **Days left:** from today (included) to the next allowance, at least 1.
- **The allowance comes from the profile, not from the wallets.** The result can
  therefore differ from the wallet balance.
- **Extra income** (income outside the "Allowance" category) counts only after
  the student decides what it is for.
- Without an allowance or allowance day there is no safe-to-spend.

**Example.** Allowance 3,000 on the 25th, today is 8 December, 800 spent since
25 November. Available: 3,000 - 800 = 2,200. Days left: 17.
Per day: 2,200 / 17 = **EGP 129.41**.

### Which recurring bills count as "upcoming"

Active recurring expenses due before the next allowance day. They lower the
amount per day, not "available".

| Rule | Counted? |
| --- | --- |
| Paused | No |
| Overdue (dates missed, not paid yet) | Yes, once for every missed date |
| Due on the allowance day | No, the new allowance pays for it |
| Weekly or daily | Every date before the allowance day |
| Recurring income | No |

**Example.** Allowance 3,000 on the 25th, today is 8 December, 500 spent. A
monthly bill of 400 was missed on 2 November and on 2 December, so 800 is still
to be paid. Per day: (3,000 - 500 - 800) / 17 = **EGP 100**. If the bill is
paused, it is 2,500 / 17 = EGP 147.06.

## Budget alerts at 80% and 100%

```
ratio = spent this month / (limit + extra income put toward this budget)
```

| Ratio | Status |
| --- | --- |
| Below 80% | OK |
| 80% up to 100% | Warning |
| 100% or more | Exceeded |

A category budget counts only that category's expenses. The overall budget
counts every expense. Amounts are rounded to piastres, so 0.1 + 0.7 reaches 80%
of 1.00.

**Example.** With a limit of 100, spending 85 is a warning ("Food is at 85%")
and spending 130 is exceeded ("You're EGP 30.00 over this month.").

Notifications:

- Each alert is shown once per budget, month and level. Sent alerts are saved on
  the phone, so a restart does not repeat them.
- There are two switches, 80% and 100%. If only 80% is on, an exceeded budget is
  still announced, as a warning. Turning 100% on later announces it again as
  exceeded.

## Savings goals

```
expected by now = target x days since the goal was created / days from creation to deadline
per month       = remaining / max(1, days to deadline / 30.4375)
```

30.4375 is the average length of a month in days. A goal is **on track** when
the saved amount is at least "expected by now", otherwise it is **behind**. With
less than a month left, the monthly amount is everything that remains. A goal
without a deadline has no monthly amount.

**Example.** Target 12,000, created 90 days ago, due in 90 days. Expected by
now: 6,000. With 7,000 saved the goal is on track, and the remaining 5,000 needs
5,000 x 30.4375 / 90 = **EGP 1,690.97 per month**.

## Notification schedule

Every switch is off until the student turns it on.

| Notification | When |
| --- | --- |
| Budget alert | As soon as a budget reaches 80% or 100% |
| Allowance reminder | 9:00 on the allowance day, next 6 allowance days |
| Bill reminder | 9:00 the day before the bill, for the next 60 days, at most 30 |
| Settle-up reminder | Every Saturday at 18:00 while you owe money in a group, next 4 weeks |

- An allowance day of 31 becomes the last day of a shorter month.
- If 9:00 on the day before has passed, the bill reminder comes at 9:00 on the
  due day. Dates that are already overdue get no reminder.
- Daily rules, paused rules and recurring income get no bill reminder.
- The settle-up reminder adds up every group where you owe money. Groups where
  you are owed money do not count, because only the person who owes can pay.
- The schedule is planned again when the app opens or a recurring rule changes.
  Groups need the internet, so a payment a friend records on their own phone
  reaches the reminder the next time the app is opened online.

**Example.** It is 25 December, 12:00, and rent is due on 5 January. The
reminder comes on **4 January at 9:00**. If rent were due on 26 December, 9:00
today has already passed, so it would come on 26 December at 9:00.

These are local notifications: the phone schedules them, so they need no server
and work offline.
