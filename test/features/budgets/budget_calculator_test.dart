import 'package:fintrack/features/budgets/data/budget_models.dart';
import 'package:fintrack/features/budgets/data/income_allocation_models.dart';
import 'package:fintrack/features/budgets/logic/budget_calculator.dart';
import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/categories/data/mock_category_repository.dart';
import 'package:fintrack/features/recurring/data/recurring_models.dart';
import 'package:fintrack/features/reports/data/forecast_models.dart';
import 'package:fintrack/features/reports/logic/spending_forecast.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:flutter_test/flutter_test.dart';

AppTransaction tx(String id, DateTime at, double amount,
        {String? category, EntryType type = EntryType.expense, bool isAdjustment = false}) =>
    AppTransaction(
      id: id,
      walletId: 'w',
      categoryId: category,
      type: type,
      amount: amount,
      occurredAt: at,
      isAdjustment: isAdjustment,
    );

IncomeAllocation toSafe(String txnId) =>
    IncomeAllocation(id: 'a-$txnId', transactionId: txnId, use: IncomeUse.safeToSpend);

IncomeAllocation toCategory(String txnId, String? category) => IncomeAllocation(
    id: 'a-$txnId', transactionId: txnId, use: IncomeUse.category, categoryId: category);

AppTransaction income(String id, DateTime at, double amount, {String category = 'c-tutoring'}) =>
    tx(id, at, amount, category: category, type: EntryType.income);

Budget budget(String id, String? category, double limit, {DateTime? month}) =>
    Budget(id: id, categoryId: category, month: month ?? DateTime(2026, 12), limitAmount: limit);

void main() {
  group('statusFor (80% / 100% rule)', () {
    test('below 80% is ok', () => expect(statusFor(0.79), BudgetStatus.ok));
    test('exactly 80% is a warning', () => expect(statusFor(0.8), BudgetStatus.warning));
    test('99% is still a warning', () => expect(statusFor(0.99), BudgetStatus.warning));
    test('exactly 100% is exceeded', () => expect(statusFor(1.0), BudgetStatus.exceeded));
    test('over 100% is exceeded', () => expect(statusFor(1.4), BudgetStatus.exceeded));
  });

  group('progressFor', () {
    final txns = [
      tx('1', DateTime(2026, 12, 3), 100, category: 'c-food'),
      tx('2', DateTime(2026, 12, 9), 50, category: 'c-food'),
      tx('3', DateTime(2026, 12, 9), 70, category: 'c-transport'),
      tx('4', DateTime(2026, 11, 30), 999, category: 'c-food'), // other month
      tx('5', DateTime(2027, 1, 1), 999, category: 'c-food'), // other month
      tx('6', DateTime(2026, 12, 5), 3000, category: 'c-allowance', type: EntryType.income),
    ];

    test('category budget counts only that category, expenses, same month', () {
      final p = progressFor(budget('b', 'c-food', 200), txns);
      expect(p.spent, 150);
      expect(p.remaining, 50);
      expect(p.ratio, 0.75);
      expect(p.status, BudgetStatus.ok);
    });

    test('overall budget counts every expense, ignores income', () {
      final p = progressFor(budget('b', null, 200), txns);
      expect(p.spent, 220);
      expect(p.remaining, -20);
      expect(p.status, BudgetStatus.exceeded);
    });

    test('no spending → 0 and ok', () {
      final p = progressFor(budget('b', 'c-health', 100), txns);
      expect(p.spent, 0);
      expect(p.status, BudgetStatus.ok);
    });

    test('rounds to piastres so 0.1 + 0.7 hits the 80% threshold', () {
      final p = progressFor(budget('b', 'c-food', 1), [
        tx('a', DateTime(2026, 12, 1), 0.1, category: 'c-food'),
        tx('b', DateTime(2026, 12, 2), 0.7, category: 'c-food'),
      ]);
      expect(p.spent, 0.8);
      expect(p.status, BudgetStatus.warning);
    });
  });

  test('alertsFor keeps warning + exceeded, most at-risk first', () {
    final all = [
      BudgetProgress(budget: budget('ok', 'a', 100), spent: 10),
      BudgetProgress(budget: budget('warn', 'b', 100), spent: 85),
      BudgetProgress(budget: budget('over', 'c', 100), spent: 130),
    ];
    expect(alertsFor(all).map((p) => p.budget.id), ['over', 'warn']);
  });

  group('previousAllowanceDate', () {
    test('allowance later this month → last month',
        () => expect(previousAllowanceDate(DateTime(2026, 12, 8), 25), DateTime.utc(2026, 11, 25)));
    test('allowance earlier this month → this month',
        () => expect(previousAllowanceDate(DateTime(2026, 12, 28), 25), DateTime.utc(2026, 12, 25)));
    test('on allowance day → today',
        () => expect(previousAllowanceDate(DateTime(2026, 12, 25), 25), DateTime.utc(2026, 12, 25)));
    test('day 31 in a short month → last day of that month',
        () => expect(previousAllowanceDate(DateTime(2026, 3, 10), 31), DateTime.utc(2026, 2, 28)));
    test('crosses the year',
        () => expect(previousAllowanceDate(DateTime(2027, 1, 3), 25), DateTime.utc(2026, 12, 25)));
  });

  group('safeToSpend', () {
    final now = DateTime(2026, 12, 8, 14);
    final txns = [
      tx('before', DateTime(2026, 11, 20), 400), // before last allowance (Nov 25)
      tx('a', DateTime(2026, 11, 26), 500),
      tx('b', DateTime(2026, 12, 5), 300),
      tx('income', DateTime(2026, 12, 6), 1000, type: EntryType.income),
      tx('future', DateTime(2026, 12, 9), 700), // scheduled after now
    ];

    test('(allowance − spent since last allowance) / days left', () {
      final s = safeToSpend(monthlyAllowance: 3000, allowanceDay: 25, txns: txns, now: now)!;
      expect(s.spent, 800);
      expect(s.available, 2200);
      expect(s.daysLeft, 17); // Dec 8 → Dec 25
      expect(s.perDay, 129.41); // 2200 / 17
      expect(s.nextAllowance, DateTime.utc(2026, 12, 25));
      expect(s.isOverAllowance, isFalse);
    });

    test('over the allowance → 0 per day', () {
      final s = safeToSpend(monthlyAllowance: 500, allowanceDay: 25, txns: txns, now: now)!;
      expect(s.perDay, 0);
      expect(s.available, -300);
      expect(s.isOverAllowance, isTrue);
    });

    test('day before allowance → 1 day left', () {
      final s = safeToSpend(
          monthlyAllowance: 1000, allowanceDay: 25, txns: const [], now: DateTime(2026, 12, 24, 23));
      expect(s!.daysLeft, 1);
      expect(s.perDay, 1000);
    });

    test('no allowance or day → null', () {
      expect(safeToSpend(monthlyAllowance: null, allowanceDay: 25, txns: txns, now: now), isNull);
      expect(safeToSpend(monthlyAllowance: 3000, allowanceDay: null, txns: txns, now: now), isNull);
    });
  });

  group('safeToSpend with upcoming recurring bills', () {
    // Allowance 3000 on the 25th, today Dec 8, spent 500 → 2500 left, 17 days.
    final now = DateTime(2026, 12, 8, 14);
    final txns = [tx('1', DateTime(2026, 12, 1), 500, category: 'c-food')];

    RecurringRule bill(String id, DateTime due, double amount,
            {bool isActive = true,
            EntryType type = EntryType.expense,
            RecurringFrequency frequency = RecurringFrequency.monthly}) =>
        RecurringRule(
          id: id,
          walletId: 'w',
          type: type,
          amount: amount,
          frequency: frequency,
          nextRunAt: due,
          isActive: isActive,
        );

    SafeToSpend calc(List<RecurringRule> rules) => safeToSpend(
        monthlyAllowance: 3000,
        allowanceDay: 25,
        txns: txns,
        now: now,
        recurringRules: rules)!;

    test('no bills = same as before', () {
      final s = calc(const []);
      expect(s.upcomingBills, 0);
      expect(s.available, 2500);
      expect(s.perDay, 147.06); // 2500 / 17
    });

    test('paused rule is excluded', () {
      final s = calc([bill('p', DateTime(2026, 12, 15, 12), 400, isActive: false)]);
      expect(s.upcomingBills, 0);
      expect(s.perDay, 147.06);
    });

    test('overdue monthly rule counts every missed date', () {
      // Nov 2 and Dec 2 were both missed.
      final s = calc([bill('o', DateTime(2026, 11, 2, 12), 400)]);
      expect(s.upcomingBills, 800);
      expect(s.perDay, 100); // 1700 / 17
    });

    test('multiple bills are summed', () {
      final s = calc([
        bill('today', DateTime(2026, 12, 8, 12), 100),
        bill('mid', DateTime(2026, 12, 15, 12), 250.5),
        bill('last-day', DateTime(2026, 12, 24, 12), 49.5),
      ]);
      expect(s.upcomingBills, 400);
      expect(s.available, 2500); // bills only lower the daily amount
      expect(s.perDay, 123.53); // 2100 / 17
    });

    test('a weekly rule counts every date before the allowance', () {
      // Dec 8, 15 and 22; Dec 29 is after it.
      final s = calc([
        bill('w', DateTime(2026, 12, 8, 12), 100, frequency: RecurringFrequency.weekly),
      ]);
      expect(s.upcomingBills, 300);
      expect(s.perDay, 129.41); // 2200 / 17
    });

    test('a daily rule counts every day, but not the allowance day', () {
      // Dec 20..24.
      final s = calc([
        bill('d', DateTime(2026, 12, 20, 12), 10, frequency: RecurringFrequency.daily),
      ]);
      expect(s.upcomingBills, 50);
      expect(s.perDay, 144.12); // 2450 / 17
    });

    test('a bill due on the allowance day is excluded', () {
      final s = calc([bill('a', DateTime(2026, 12, 25, 12), 400)]);
      expect(s.upcomingBills, 0);
      expect(s.perDay, 147.06);
    });

    test('overdue weekly rule counts every missed date and every date ahead', () {
      // Missed: Nov 2, 9, 16, 23, 30 and Dec 7. Ahead: Dec 14 and 21.
      final s = calc([
        bill('o', DateTime(2026, 11, 2, 12), 100, frequency: RecurringFrequency.weekly),
      ]);
      expect(s.upcomingBills, 800);
      expect(s.perDay, 100); // 1700 / 17
    });

    test('bills after the next allowance and recurring income are ignored', () {
      final s = calc([
        bill('later', DateTime(2026, 12, 26, 12), 400),
        bill('salary', DateTime(2026, 12, 15, 12), 900, type: EntryType.income),
      ]);
      expect(s.upcomingBills, 0);
      expect(s.perDay, 147.06);
    });

    test('bills bigger than what is left give 0 a day, not a negative amount', () {
      final s = calc([bill('rent', DateTime(2026, 12, 15, 12), 2600)]);
      expect(s.perDay, 0);
      expect(s.isOverAllowance, isFalse); // nothing overspent yet
    });
  });

  group('buildOverview', () {
    final expense = defaultCategories.where((c) => c.type == EntryType.expense).toList();
    final txns = [
      tx('1', DateTime(2026, 12, 2), 90, category: 'c-food'),
      tx('2', DateTime(2026, 12, 3), 330, category: 'c-groceries'),
    ];

    BudgetOverview build({required DateTime month, List<Budget>? budgets}) => buildOverview(
          month: month,
          now: DateTime(2026, 12, 10),
          budgets: budgets ??
              [
                budget('overall', null, 1000),
                budget('food', 'c-food', 600),
                budget('groc', 'c-groceries', 350),
              ],
          monthTxns: txns,
          periodTxns: txns,
          expenseCategories: expense,
          monthlyAllowance: 3000,
          allowanceDay: 1,
        );

    test('splits overall and category budgets, sorted most at-risk first', () {
      final o = build(month: DateTime(2026, 12));
      expect(o.isCurrentMonth, isTrue);
      expect(o.overall!.spent, 420);
      expect(o.categoryBudgets.map((p) => p.budget.id), ['groc', 'food']);
      expect(o.alerts.map((p) => p.budget.id), ['groc']);
      expect(o.safeToSpend, isNotNull);
      expect(o.isEmpty, isFalse);
    });

    test('picker hides budgeted categories and overall once used', () {
      final o = build(month: DateTime(2026, 12));
      final ids = o.availableCategories.map((c) => c.id);
      expect(ids, isNot(contains('c-food')));
      expect(ids, contains('c-transport'));
      expect(o.canAddOverall, isFalse);
    });

    test('empty month', () {
      final o = build(month: DateTime(2026, 12), budgets: const []);
      expect(o.isEmpty, isTrue);
      expect(o.alerts, isEmpty);
      expect(o.canAddOverall, isTrue);
      expect(o.availableCategories, hasLength(expense.length));
    });

    test('past month has no safe-to-spend', () {
      final o = build(month: DateTime(2026, 11), budgets: const []);
      expect(o.isCurrentMonth, isFalse);
      expect(o.safeToSpend, isNull);
    });
  });

  group('extra income', () {
    final incomeCats = defaultCategories.where((c) => c.type == EntryType.income).toList();
    final allowanceIds = {for (final c in incomeCats) if (isAllowanceCategory(c)) c.id};

    test('only the default "Allowance" income category is the allowance', () {
      expect(allowanceIds, {'c-allowance'});
      expect(
        isAllowanceCategory(const Category(id: 'x', name: 'Allowance', type: EntryType.income)),
        isFalse, // a user's own category with the same name
      );
    });

    test('extraIncomeIn: skips allowance, expenses, other dates; undecided first', () {
      final txns = [
        income('allow', DateTime(2026, 12, 1), 3000, category: 'c-allowance'),
        income('old', DateTime(2026, 11, 30), 100),
        income('a', DateTime(2026, 12, 3), 200),
        income('b', DateTime(2026, 12, 6), 300, category: 'c-gift'),
        income('c', DateTime(2026, 12, 7), 50),
        income('future', DateTime(2026, 12, 20), 999),
        tx('spend', DateTime(2026, 12, 4), 80, category: 'c-food'),
      ];
      final list = extraIncomeIn(txns,
          from: DateTime(2026, 12, 1),
          to: DateTime(2026, 12, 8),
          allowanceCategoryIds: allowanceIds,
          allocations: [toSafe('c')]);
      expect(list.map((e) => e.transaction.id), ['b', 'a', 'c']);
      expect(list.last.countsTowardSafeToSpend, isTrue);
      expect(list.first.isPending, isTrue);
    });

    test('a decision whose budget category was deleted is asked again', () {
      final e = ExtraIncome(
          transaction: income('a', DateTime(2026, 12, 3), 200), allocation: toCategory('a', null));
      expect(e.isPending, isTrue);
      expect(e.categoryId, isNull);
    });

    group('safeToSpend with extra income', () {
      // Allowance 3000 on the 25th, today Dec 8 → period Nov 25..Dec 8, 17 days left.
      final now = DateTime(2026, 12, 8, 14);
      final spending = [
        tx('food', DateTime(2026, 12, 1), 200, category: 'c-food'),
        tx('bus', DateTime(2026, 12, 2), 300, category: 'c-transport'),
      ];
      ExtraIncome extra(String id, double amount, [IncomeAllocation? a]) => ExtraIncome(
          transaction: income(id, DateTime(2026, 12, 5), amount), allocation: a);

      SafeToSpend calc(List<ExtraIncome> extraIncome) => safeToSpend(
          monthlyAllowance: 3000, allowanceDay: 25, txns: spending, now: now, extraIncome: extraIncome)!;

      test('undecided income is not counted but is reported', () {
        final s = calc([extra('p', 80)]);
        expect(s.available, 2500); // 3000 − 500
        expect(s.pendingIncome, 80);
        expect(s.extraIncome, 0);
      });

      test('income counted toward safe-to-spend is added', () {
        final s = calc([extra('s', 500, toSafe('s'))]);
        expect(s.extraIncome, 500);
        expect(s.available, 3000); // 3000 + 500 − 500
        expect(s.perDay, 176.47); // 3000 / 17
      });

      test('income put toward a budget covers that category\'s spending, up to its amount', () {
        final s = calc([
          extra('f', 500, toCategory('f', 'c-food')), // covers all 200 of food
          extra('t', 100, toCategory('t', 'c-transport')), // covers 100 of 300 transport
          extra('s', 250, toSafe('s')),
          extra('p', 80),
        ]);
        expect(s.spent, 500);
        expect(s.coveredByBudgetIncome, 300);
        expect(s.extraIncome, 250);
        expect(s.pendingIncome, 80);
        expect(s.available, 3050); // 3000 + 250 − 500 + 300
        expect(s.perDay, 179.41); // 3050 / 17
      });

      test('extra income outside the period is ignored', () {
        final before = ExtraIncome(
            transaction: income('old', DateTime(2026, 11, 20), 999), allocation: toSafe('old'));
        expect(calc([before]).available, 2500);
      });
    });

    group('buildOverview with extra income', () {
      final expense = defaultCategories.where((c) => c.type == EntryType.expense).toList();
      final txns = [
        income('allow', DateTime(2026, 12, 1), 3000, category: 'c-allowance'),
        income('tutor', DateTime(2026, 12, 4), 200),
        income('gift', DateTime(2026, 12, 6), 150, category: 'c-gift'),
        tx('1', DateTime(2026, 12, 2), 90, category: 'c-food'),
      ];

      BudgetOverview build({required DateTime month, List<IncomeAllocation> allocations = const []}) =>
          buildOverview(
            month: month,
            now: DateTime(2026, 12, 10),
            budgets: [
              budget('overall', null, 1000, month: month),
              budget('food', 'c-food', 600, month: month),
            ],
            monthTxns: txns.where((t) => t.occurredAt.month == month.month).toList(),
            periodTxns: txns,
            expenseCategories: expense,
            incomeCategories: incomeCats,
            allocations: allocations,
            monthlyAllowance: 3000,
            allowanceDay: 1,
          );

      test('lists extra income (not the allowance), all undecided at first', () {
        final o = build(month: DateTime(2026, 12));
        expect(o.extraIncome.map((e) => e.transaction.id), ['gift', 'tutor']);
        expect(o.pendingIncomeCount, 2);
        expect(o.safeToSpend!.pendingIncome, 350);
        expect(o.canPutTowardBudget(o.extraIncome.first), isTrue);
      });

      test('income put toward a category raises that budget only', () {
        final o = build(month: DateTime(2026, 12), allocations: [toCategory('tutor', 'c-food')]);
        final food = o.categoryBudgets.single;
        expect(food.extra, 200);
        expect(food.limit, 800);
        expect(food.remaining, 710);
        expect(o.overall!.limit, 1000); // overall unchanged
        expect(o.safeToSpend!.coveredByBudgetIncome, 90);
      });

      test('past months: nothing to decide, but earlier decisions still apply', () {
        final o = build(month: DateTime(2026, 11));
        expect(o.extraIncome, isEmpty);
      });

      test('income from an earlier month can only go to safe-to-spend', () {
        final o = build(month: DateTime(2026, 12));
        final lastMonth = ExtraIncome(transaction: income('x', DateTime(2026, 11, 28), 10));
        expect(o.canPutTowardBudget(lastMonth), isFalse);
      });
    });
  });

  group('paceFor (detail screen)', () {
    final dec25 = DateTime(2026, 12, 25, 12);
    BudgetProgress progress(double limit, double spent) =>
        BudgetProgress(budget: budget('b', 'c-food', limit), spent: spent);

    test('per day = remaining / days left in the month, today included', () {
      final pace = paceFor(progress(350, 320), dec25)!;
      expect(pace.daysLeft, 7); // Dec 25..31
      expect(pace.perDay, 4.29); // 30 / 7
    });

    test('already over → 0 per day', () {
      expect(paceFor(progress(120, 150), dec25)!.perDay, 0);
    });

    test('last day of the month → 1 day left', () {
      expect(paceFor(progress(100, 40), DateTime(2026, 12, 31, 9))!.daysLeft, 1);
    });

    test('other months → no pace', () {
      expect(paceFor(progress(100, 40), DateTime(2027, 1, 2)), isNull);
    });
  });

  group('willGoOverBudget (warning from the M5 forecast)', () {
    final dec25 = DateTime(2026, 12, 25, 12);
    BudgetProgress progress(double limit, double spent) =>
        BudgetProgress(budget: budget('b', 'c-food', limit), spent: spent);

    SpendingForecastResult forecast(List<AppTransaction> txns, double limit) =>
        SpendingForecast.forMonth(
          month: DateTime(2026, 12),
          transactions: txns,
          asOf: dec25,
          budgetLimit: limit,
          categoryId: 'c-food',
        );

    // Food spent every other day for a month: 20 EGP per day on average.
    final steady = [
      for (var day = 1; day <= 25; day++) tx('f$day', DateTime(2026, 12, day, 9), 20, category: 'c-food'),
    ];

    test('forecast above the limit → warning', () {
      // 500 so far + 20 × 6 days left = 620 > 600
      expect(willGoOverBudget(progress(600, 500), forecast(steady, 600)), isTrue);
    });

    test('forecast below the limit → no warning', () {
      expect(willGoOverBudget(progress(900, 500), forecast(steady, 900)), isFalse);
    });

    test('uses the recent pace, not the whole month', () {
      // 300 spent on Dec 1–3, nothing since. The old whole-month average
      // (300 / 25 × 31 = 372) would warn for a 350 limit; the forecast does not.
      final early = [for (var d = 1; d <= 3; d++) tx('e$d', DateTime(2026, 12, d, 9), 100, category: 'c-food')];
      expect(willGoOverBudget(progress(350, 300), forecast(early, 350)), isFalse);
    });

    test('not enough history → no warning', () {
      // First transaction was 3 days ago: fewer than 7 days of history.
      final fresh = [tx('n', DateTime(2026, 12, 22, 9), 500, category: 'c-food')];
      final result = forecast(fresh, 100);
      expect(result.status, ForecastStatus.insufficientData);
      expect(willGoOverBudget(progress(100, 500), result), isFalse);
    });

    test('no forecast (still loading) → no warning', () {
      expect(willGoOverBudget(progress(100, 90), null), isFalse);
    });

    test('already over the limit → no "will go over" (the alert says so)', () {
      expect(willGoOverBudget(progress(100, 120), forecast(steady, 100)), isFalse);
    });
  });

  group('buildBudgetDetail', () {
    final expense = defaultCategories.where((c) => c.type == EntryType.expense).toList();
    final incomeCats = defaultCategories.where((c) => c.type == EntryType.income).toList();
    final txns = [
      tx('old', DateTime(2026, 12, 2), 40, category: 'c-food'),
      tx('new', DateTime(2026, 12, 9), 60, category: 'c-food'),
      tx('bus', DateTime(2026, 12, 5), 30, category: 'c-transport'),
      tx('nov', DateTime(2026, 11, 28), 99, category: 'c-food'),
      income('tutor', DateTime(2026, 12, 4), 200),
      income('gift', DateTime(2026, 12, 6), 50, category: 'c-gift'),
    ];
    final food = budget('food', 'c-food', 300);
    final overall = budget('overall', null, 1000);

    BudgetDetail detailFor(Budget b) {
      final overview = buildOverview(
        month: DateTime(2026, 12),
        now: DateTime(2026, 12, 10),
        budgets: [overall, food],
        monthTxns: txns,
        periodTxns: txns,
        expenseCategories: expense,
        incomeCategories: incomeCats,
        allocations: [toCategory('tutor', 'c-food'), toSafe('gift')],
        monthlyAllowance: 3000,
        allowanceDay: 1,
      );
      return buildBudgetDetail(overview: overview, budget: b, monthTxns: txns, now: DateTime(2026, 12, 10));
    }

    test("only this category's expenses in its month, newest first", () {
      final d = detailFor(food);
      expect(d.transactions.map((t) => t.id), ['new', 'old']);
      expect(d.progress.spent, 100);
      expect(d.category!.name, 'Food & Drinks');
    });

    test('extra income put toward this category, and the raised limit', () {
      final d = detailFor(food);
      expect(d.extraIncome.map((e) => e.transaction.id), ['tutor']);
      expect(d.progress.limit, 500); // 300 + 200
    });

    test('overall budget: every expense, no extra income', () {
      final d = detailFor(overall);
      expect(d.transactions.map((t) => t.id), ['new', 'bus', 'old']);
      expect(d.extraIncome, isEmpty);
    });

    test("works even if the overview doesn't have the budget yet", () {
      final d = detailFor(budget('groc', 'c-groceries', 100));
      expect(d.progress.spent, 0);
      expect(d.transactions, isEmpty);
      expect(d.pace!.perDay, 4.55); // 100 / 22 days (Dec 10..31)
    });
  });

  // Balance corrections and opening balances (isAdjustment) change a wallet's
  // balance but are neither spending nor income, so budgets must ignore them.
  group('adjustments are ignored', () {
    final day = DateTime(2026, 12, 5);
    // +200: the real balance was higher than the stored one (an income row).
    final plus200 = tx('adj+', day, 200, type: EntryType.income, isAdjustment: true);
    // −200: the real balance was lower (an expense row).
    final minus200 = tx('adj-', day, 200, isAdjustment: true);
    final allowanceIds = {
      for (final c in defaultCategories)
        if (c.type == EntryType.income && isAllowanceCategory(c)) c.id,
    };

    test('sumExpenses skips a -200 adjustment (and a +200 one)', () {
      final real = tx('real', day, 100, category: 'c-food');
      expect(sumExpenses([real, minus200]), 100);
      expect(sumExpenses([real, plus200]), 100);
      expect(sumExpenses([minus200]), 0);
    });

    test('a -200 adjustment does not count against a budget', () {
      final inFood = tx('adj-food', day, 200, category: 'c-food', isAdjustment: true);
      final real = tx('real', day, 100, category: 'c-food');
      expect(progressFor(budget('b', 'c-food', 300), [real, inFood]).spent, 100);
      expect(progressFor(budget('all', null, 300), [real, minus200, inFood]).spent, 100);
    });

    test('extraIncomeIn skips a +200 adjustment (and a -200 one)', () {
      final real = income('tutor', day, 50);
      final list = extraIncomeIn([real, plus200, minus200],
          from: DateTime(2026, 12, 1),
          to: DateTime(2026, 12, 8),
          allowanceCategoryIds: allowanceIds,
          allocations: const []);
      expect(list.map((e) => e.transaction.id), ['tutor']);
    });

    group('in a whole overview and detail', () {
      final expense = defaultCategories.where((c) => c.type == EntryType.expense).toList();
      final incomeCats = defaultCategories.where((c) => c.type == EntryType.income).toList();
      final now = DateTime(2026, 12, 10);
      final foodAdjustment = tx('adj-food', day, 200, category: 'c-food', isAdjustment: true);
      final real = [
        tx('food', DateTime(2026, 12, 2), 100, category: 'c-food'),
        income('tutor', DateTime(2026, 12, 3), 50),
      ];
      final food = budget('food', 'c-food', 300);
      final overall = budget('overall', null, 1000);

      BudgetOverview overview(List<AppTransaction> txns) => buildOverview(
            month: DateTime(2026, 12),
            now: now,
            budgets: [overall, food],
            monthTxns: txns,
            periodTxns: txns,
            expenseCategories: expense,
            incomeCategories: incomeCats,
            allocations: const [],
            monthlyAllowance: 3000,
            allowanceDay: 1,
          );

      test('safe-to-spend: a -200 adjustment takes nothing away', () {
        final without = overview(real).safeToSpend!;
        final withAdj = overview([...real, minus200, foodAdjustment]).safeToSpend!;
        expect(withAdj.spent, without.spent);
        expect(withAdj.spent, 100);
        expect(withAdj.available, without.available);
        expect(withAdj.perDay, without.perDay);
      });

      test('safe-to-spend: a +200 adjustment is not extra income', () {
        final without = overview(real).safeToSpend!;
        final withAdj = overview([...real, plus200]);
        expect(withAdj.extraIncome.map((e) => e.transaction.id), ['tutor']);
        expect(withAdj.safeToSpend!.pendingIncome, without.pendingIncome);
        expect(withAdj.safeToSpend!.pendingIncome, 50); // only the tutoring
        expect(withAdj.safeToSpend!.available, without.available);
      });

      test('budgets: adjustments change no spent amount', () {
        final o = overview([...real, minus200, plus200, foodAdjustment]);
        expect(o.overall!.spent, 100);
        expect(o.categoryBudgets.single.spent, 100);
      });

      test('detail list leaves out -200 and +200 adjustments', () {
        final txns = [...real, minus200, plus200, foodAdjustment];
        final o = overview(txns);
        final categoryDetail =
            buildBudgetDetail(overview: o, budget: food, monthTxns: txns, now: now);
        expect(categoryDetail.transactions.map((t) => t.id), ['food']);
        expect(categoryDetail.progress.spent, 100);

        final overallDetail =
            buildBudgetDetail(overview: o, budget: overall, monthTxns: txns, now: now);
        expect(overallDetail.transactions.map((t) => t.id), ['food']); // list matches the total
        expect(overallDetail.progress.spent, 100);
        expect(overallDetail.extraIncome.map((e) => e.transaction.id), isEmpty);
      });
    });
  });
}
