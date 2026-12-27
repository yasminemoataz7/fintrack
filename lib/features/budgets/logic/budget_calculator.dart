// Budget rules as plain functions (no Flutter, no Riverpod) so they are easy
// to unit-test.
import 'dart:math';

import '../../auth/logic/allowance_dates.dart';
import '../../categories/data/category_models.dart';
import '../../recurring/data/recurring_models.dart';
import '../../recurring/logic/recurring_schedule.dart';
import '../../reports/data/forecast_models.dart';
import '../../transactions/data/transaction_models.dart';
import '../data/budget_models.dart';
import '../data/income_allocation_models.dart';

/// At or above this share of the limit a budget shows a warning (80%).
const budgetWarningRatio = 0.8;

/// At or above this share of the limit a budget is exceeded (100%).
const budgetExceededRatio = 1.0;

enum BudgetStatus { ok, warning, exceeded }

BudgetStatus statusFor(double ratio) {
  if (ratio >= budgetExceededRatio) return BudgetStatus.exceeded;
  if (ratio >= budgetWarningRatio) return BudgetStatus.warning;
  return BudgetStatus.ok;
}

/// A budget plus how much of it has been spent.
class BudgetProgress {
  const BudgetProgress({required this.budget, required this.spent, this.extra = 0});

  final Budget budget;
  final double spent;

  /// Extra income the student put toward this budget this month.
  final double extra;

  /// The limit the student set plus [extra].
  double get limit => _cents(budget.limitAmount + extra);
  double get ratio => limit <= 0 ? 0 : spent / limit;

  /// Negative when over budget.
  double get remaining => _cents(limit - spent);
  BudgetStatus get status => statusFor(ratio);
}

/// Sum of expense amounts, rounded to piastres to avoid 0.1 + 0.2 issues.
/// Balance corrections and opening balances ([AppTransaction.isAdjustment])
/// are not spending, so they are skipped.
double sumExpenses(Iterable<AppTransaction> txns) => _cents(
    txns.where((t) => t.type == EntryType.expense && !t.isAdjustment).fold(0.0, (s, t) => s + t.amount));

double _cents(double v) => (v * 100).roundToDouble() / 100;

/// Spending against [budget] in its month: one category, or every expense
/// for the overall budget.
BudgetProgress progressFor(Budget budget, Iterable<AppTransaction> txns, {double extra = 0}) {
  final start = monthOf(budget.month);
  final end = DateTime(start.year, start.month + 1);
  final relevant = txns.where((t) =>
      !t.occurredAt.isBefore(start) &&
      t.occurredAt.isBefore(end) &&
      (budget.isOverall || t.categoryId == budget.categoryId));
  return BudgetProgress(budget: budget, spent: sumExpenses(relevant), extra: extra);
}

/// Budgets at 80% or more, most at-risk first. Feeds the on-screen banner
/// now and the 80% / 100% notifications later.
List<BudgetProgress> alertsFor(Iterable<BudgetProgress> all) =>
    all.where((p) => p.status != BudgetStatus.ok).toList()
      ..sort((a, b) => b.ratio.compareTo(a.ratio));

/// The default income category the allowance is logged under (seeded in
/// schema.sql as 'Allowance'). Income in any other category is "extra".
bool isAllowanceCategory(Category c) =>
    c.isDefault && c.type == EntryType.income && c.name == 'Allowance';

/// One income that isn't the allowance, plus what the student decided.
class ExtraIncome {
  const ExtraIncome({required this.transaction, this.allocation});

  final AppTransaction transaction;

  /// Null = not decided yet.
  final IncomeAllocation? allocation;

  double get amount => transaction.amount;

  /// Not decided yet (or its budget category was deleted): ask the student.
  bool get isPending => allocation == null || !allocation!.isUsable;
  bool get countsTowardSafeToSpend => !isPending && allocation!.use == IncomeUse.safeToSpend;

  /// The category budget it was put toward, if any.
  String? get categoryId =>
      !isPending && allocation!.use == IncomeUse.category ? allocation!.categoryId : null;
}

/// Income transactions in [from]..[to] that aren't the allowance, joined with
/// their decision. Undecided first, then newest first. Balance corrections
/// and opening balances ([AppTransaction.isAdjustment]) are not income, so
/// they are skipped.
List<ExtraIncome> extraIncomeIn(
  Iterable<AppTransaction> txns, {
  required DateTime from,
  required DateTime to,
  required Set<String> allowanceCategoryIds,
  required Iterable<IncomeAllocation> allocations,
}) {
  final byTxn = {for (final a in allocations) a.transactionId: a};
  final list = [
    for (final t in txns)
      if (t.type == EntryType.income &&
          !t.isAdjustment &&
          !allowanceCategoryIds.contains(t.categoryId) &&
          !t.occurredAt.isBefore(from) &&
          !t.occurredAt.isAfter(to))
        ExtraIncome(transaction: t, allocation: byTxn[t.id]),
  ];
  return list
    ..sort((a, b) {
      if (a.isPending != b.isPending) return a.isPending ? -1 : 1;
      return b.transaction.occurredAt.compareTo(a.transaction.occurredAt);
    });
}

/// Extra income put toward each category budget, by category id.
Map<String, double> extraByCategory(Iterable<ExtraIncome> extra) {
  final out = <String, double>{};
  for (final e in extra) {
    final c = e.categoryId;
    if (c != null) out[c] = _cents((out[c] ?? 0) + e.amount);
  }
  return out;
}

/// The last allowance date on or before [today] (counterpart of
/// [nextAllowanceDate]). Day 31 in a short month → that month's last day.
DateTime previousAllowanceDate(DateTime today, int day) {
  final t = DateTime.utc(today.year, today.month, today.day);

  DateTime inMonth(int year, int month) {
    final lastDay = DateTime.utc(year, month + 1, 0).day;
    return DateTime.utc(year, month, day > lastDay ? lastDay : day);
  }

  final thisMonth = inMonth(t.year, t.month);
  if (!thisMonth.isAfter(t)) return thisMonth;
  return inMonth(t.year, t.month - 1);
}

/// How much the student can spend per day until the next allowance.
class SafeToSpend {
  const SafeToSpend({
    required this.perDay,
    required this.available,
    required this.spent,
    required this.daysLeft,
    required this.nextAllowance,
    this.extraIncome = 0,
    this.coveredByBudgetIncome = 0,
    this.pendingIncome = 0,
    this.upcomingBills = 0,
  });

  final double perDay;

  /// Allowance + counted extra income − spending not covered by income put
  /// toward a budget. Negative = over. [upcomingBills] are not taken off here;
  /// they only lower [perDay].
  final double available;

  /// Every expense this period.
  final double spent;

  /// Extra income the student chose to count toward safe-to-spend.
  final double extraIncome;

  /// Spending already paid for by extra income put toward a category budget,
  /// so it doesn't come out of the allowance.
  final double coveredByBudgetIncome;

  /// Extra income this period with no decision yet (not counted).
  final double pendingIncome;

  /// Recurring expenses still to be paid before the next allowance.
  final double upcomingBills;

  /// Days from today until the next allowance (today included, at least 1).
  final int daysLeft;
  final DateTime nextAllowance;

  bool get isOverAllowance => available < 0;
}

/// Start of the allowance period containing [now] (local midnight).
DateTime allowancePeriodStart(DateTime now, int allowanceDay) {
  final prev = previousAllowanceDate(now, allowanceDay);
  return DateTime(prev.year, prev.month, prev.day);
}

/// What active recurring expenses will still cost before [nextAllowance]:
/// every date not paid yet, missed ones included, up to but not including the
/// allowance day (the new allowance pays for that one).
double upcomingBillsTotal(Iterable<RecurringRule> rules, {required DateTime nextAllowance}) {
  final end = DateTime(nextAllowance.year, nextAllowance.month, nextAllowance.day);
  var total = 0.0;
  for (final r in rules) {
    if (!r.isActive || r.type != EntryType.expense) continue;
    final anchor = anchorDay(r, const []);
    for (var date = r.nextRunAt; date.isBefore(end); date = nextOccurrence(date, r.frequency, anchor)) {
      total += r.amount;
    }
  }
  return _cents(total);
}

/// available = allowance + extra income counted toward safe-to-spend
///             − (spent − spending covered by income put toward a budget)
/// perDay    = max(available − upcoming bills, 0) / days left
///
/// "Covered": income put toward category C pays for spending in C this
/// period, up to its amount: min(spent in C, income put toward C).
/// Undecided extra income is not counted (cautious until the student says).
/// Null when the allowance or allowance day is unknown.
SafeToSpend? safeToSpend({
  required double? monthlyAllowance,
  required int? allowanceDay,
  required Iterable<AppTransaction> txns,
  required DateTime now,
  Iterable<ExtraIncome> extraIncome = const [],
  Iterable<RecurringRule> recurringRules = const [],
}) {
  if (monthlyAllowance == null || allowanceDay == null) return null;
  final periodStart = allowancePeriodStart(now, allowanceDay);
  final next = nextAllowanceDate(now, allowanceDay);
  bool inPeriod(DateTime d) => !d.isBefore(periodStart) && !d.isAfter(now);

  final periodTxns = txns.where((t) => inPeriod(t.occurredAt)).toList();
  final spent = sumExpenses(periodTxns);

  final extra = extraIncome.where((e) => inPeriod(e.transaction.occurredAt)).toList();
  final counted = _cents(
      extra.where((e) => e.countsTowardSafeToSpend).fold(0.0, (s, e) => s + e.amount));
  final pending = _cents(extra.where((e) => e.isPending).fold(0.0, (s, e) => s + e.amount));

  var covered = 0.0;
  extraByCategory(extra).forEach((category, income) {
    final spentInCategory = sumExpenses(periodTxns.where((t) => t.categoryId == category));
    covered += min(spentInCategory, income);
  });
  covered = _cents(covered);

  final available = _cents(monthlyAllowance + counted - spent + covered);
  final daysLeft = max(1, daysUntil(now, next));
  final bills = upcomingBillsTotal(recurringRules, nextAllowance: next);
  return SafeToSpend(
    perDay: _cents(max(available - bills, 0) / daysLeft),
    available: available,
    spent: spent,
    daysLeft: daysLeft,
    nextAllowance: next,
    extraIncome: counted,
    coveredByBudgetIncome: covered,
    pendingIncome: pending,
    upcomingBills: bills,
  );
}

/// Everything the Budgets screen shows for one month.
class BudgetOverview {
  const BudgetOverview({
    required this.month,
    required this.isCurrentMonth,
    required this.overall,
    required this.categoryBudgets,
    required this.alerts,
    required this.safeToSpend,
    required this.categoriesById,
    required this.availableCategories,
    this.extraIncome = const [],
    this.monthExtraIncome = const [],
  });

  final DateTime month;
  final bool isCurrentMonth;
  final BudgetProgress? overall;

  /// Most at-risk first.
  final List<BudgetProgress> categoryBudgets;
  final List<BudgetProgress> alerts;

  /// Only for the current month, and only when the allowance is known.
  final SafeToSpend? safeToSpend;
  final Map<String, Category> categoriesById;

  /// Expense categories that have no budget yet this month (for the picker).
  final List<Category> availableCategories;

  /// Current month only: extra income since the allowance (or since the 1st
  /// if the allowance day is unknown), undecided first.
  final List<ExtraIncome> extraIncome;

  /// All extra income that arrived in [month], with decisions (the detail
  /// screen shows what was put toward each budget).
  final List<ExtraIncome> monthExtraIncome;

  int get pendingIncomeCount => extraIncome.where((e) => e.isPending).length;

  /// Extra income can be put toward one of these (category budgets of this
  /// month), but only if it arrived this calendar month.
  bool canPutTowardBudget(ExtraIncome e) =>
      categoryBudgets.isNotEmpty && monthOf(e.transaction.occurredAt) == month;

  bool get isEmpty => overall == null && categoryBudgets.isEmpty;
  bool get canAddOverall => overall == null;
  bool get canAddMore => canAddOverall || availableCategories.isNotEmpty;
}

BudgetOverview buildOverview({
  required DateTime month,
  required DateTime now,
  required List<Budget> budgets,
  required List<AppTransaction> monthTxns,
  required List<AppTransaction> periodTxns,
  required List<Category> expenseCategories,
  List<Category> incomeCategories = const [],
  List<IncomeAllocation> allocations = const [],
  List<RecurringRule> recurringRules = const [],
  double? monthlyAllowance,
  int? allowanceDay,
}) {
  final isCurrent = monthOf(now) == monthOf(month);
  final allowanceIds = {
    for (final c in incomeCategories)
      if (isAllowanceCategory(c)) c.id,
  };
  final monthStart = monthOf(month);

  // Income put toward a category counts in the budget of the income's month.
  final monthExtra = extraIncomeIn(
    monthTxns,
    from: monthStart,
    to: DateTime(monthStart.year, monthStart.month + 1).subtract(const Duration(microseconds: 1)),
    allowanceCategoryIds: allowanceIds,
    allocations: allocations,
  );
  final boosts = extraByCategory(monthExtra);

  // What the current-month screen lists and safe-to-spend uses.
  final extraNow = isCurrent
      ? extraIncomeIn(
          {for (final t in [...periodTxns, ...monthTxns]) t.id: t}.values,
          from: allowanceDay == null ? monthStart : allowancePeriodStart(now, allowanceDay),
          to: now,
          allowanceCategoryIds: allowanceIds,
          allocations: allocations,
        )
      : const <ExtraIncome>[];

  BudgetProgress? overall;
  final perCategory = <BudgetProgress>[];
  for (final b in budgets) {
    final p = progressFor(b, monthTxns, extra: b.isOverall ? 0 : boosts[b.categoryId] ?? 0);
    if (b.isOverall) {
      overall = p;
    } else {
      perCategory.add(p);
    }
  }
  perCategory.sort((a, b) => b.ratio.compareTo(a.ratio));

  final budgeted = budgets.map((b) => b.categoryId).toSet();
  return BudgetOverview(
    month: monthOf(month),
    isCurrentMonth: isCurrent,
    overall: overall,
    categoryBudgets: perCategory,
    alerts: alertsFor([if (overall != null) overall, ...perCategory]),
    safeToSpend: isCurrent
        ? safeToSpend(
            monthlyAllowance: monthlyAllowance,
            allowanceDay: allowanceDay,
            txns: periodTxns,
            now: now,
            extraIncome: extraNow,
            recurringRules: recurringRules,
          )
        : null,
    categoriesById: {for (final c in [...incomeCategories, ...expenseCategories]) c.id: c},
    availableCategories: expenseCategories.where((c) => !budgeted.contains(c.id)).toList(),
    extraIncome: extraNow,
    monthExtraIncome: monthExtra,
  );
}

/// What can still be spent per day in this budget this month.
class BudgetPace {
  const BudgetPace({required this.perDay, required this.daysLeft});

  /// What can still be spent per day without going over (0 when nothing is left).
  final double perDay;

  /// Days left in the month, today included.
  final int daysLeft;
}

/// perDay = max(remaining, 0) / days left in the month (today included)
/// Only for the current month; null otherwise.
BudgetPace? paceFor(BudgetProgress p, DateTime now) {
  final month = monthOf(p.budget.month);
  if (monthOf(now) != month) return null;
  final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
  final daysLeft = daysInMonth - now.day + 1;
  return BudgetPace(
    perDay: _cents(max(p.remaining, 0) / daysLeft),
    daysLeft: daysLeft,
  );
}

/// "At this pace you'll go over": M5's forecast (SpendingForecast.forMonth,
/// asked with this budget's category and limit) says the month will end above
/// the limit. Not over yet, and only when the forecast has enough data:
/// without a forecast there is no warning.
bool willGoOverBudget(BudgetProgress p, SpendingForecastResult? forecast) =>
    forecast != null &&
    forecast.status == ForecastStatus.inProgress &&
    forecast.isOverBudget &&
    p.status != BudgetStatus.exceeded;

/// Everything the budget detail screen shows.
class BudgetDetail {
  const BudgetDetail({
    required this.overview,
    required this.progress,
    required this.transactions,
    required this.extraIncome,
    required this.pace,
  });

  /// The month's overview (names, icons, and what the edit sheet needs).
  final BudgetOverview overview;
  final BudgetProgress progress;

  /// Expenses counted against this budget, newest first.
  final List<AppTransaction> transactions;

  /// Extra income the student put toward this budget.
  final List<ExtraIncome> extraIncome;

  /// Current month only.
  final BudgetPace? pace;

  Budget get budget => progress.budget;
  Category? get category => overview.categoriesById[budget.categoryId];
}

BudgetDetail buildBudgetDetail({
  required BudgetOverview overview,
  required Budget budget,
  required List<AppTransaction> monthTxns,
  required DateTime now,
}) {
  // Normally already in the overview; computed here if its stream is a step behind.
  final progress = [if (overview.overall != null) overview.overall!, ...overview.categoryBudgets]
          .where((p) => p.budget.id == budget.id)
          .firstOrNull ??
      progressFor(budget, monthTxns);

  final start = monthOf(budget.month);
  final end = DateTime(start.year, start.month + 1);
  final txns = monthTxns
      .where((t) =>
          t.type == EntryType.expense &&
          !t.isAdjustment &&
          !t.occurredAt.isBefore(start) &&
          t.occurredAt.isBefore(end) &&
          (budget.isOverall || t.categoryId == budget.categoryId))
      .toList()
    ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));

  return BudgetDetail(
    overview: overview,
    progress: progress,
    transactions: txns,
    extraIncome: budget.isOverall
        ? const []
        : overview.monthExtraIncome.where((e) => e.categoryId == budget.categoryId).toList(),
    pace: paceFor(progress, now),
  );
}
