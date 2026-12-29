import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../l10n/app_localizations.dart';
import '../data/budget_models.dart';
import '../logic/budget_calculator.dart';
import '../logic/budget_providers.dart';
import 'budget_editor_sheet.dart';
import 'budget_forecast_card.dart';
import 'budget_icons.dart';
import 'budget_widgets.dart';
import 'income_decision_sheet.dart';

/// btwryny safe-to-spend, overall budget and category budgets for
/// one month, with 80% / 100% warnings. 
/// we mbt3mlsh ay math aw logic hya bts2l 
/// el logic layer for data 
///
/// The selected month is ephemeral UI state: only this screen uses it, so it
/// lives here with setState instead of in a global provider (Lecture 6).
/// we hna mstkhdmyn statefull hna el data bttghyr 3ady
class BudgetsScreen extends ConsumerStatefulWidget { // ashan hdkhl haga b2ydy
  const BudgetsScreen({super.key});

  @override
  ConsumerState<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends ConsumerState<BudgetsScreen> {
  late DateTime _month;

 // btshtghl mra whda bs lma el screen btft7
  @override
  void initState() {
    super.initState();
    _month = monthOf(ref.read(budgetClockProvider)()); //ref.read ashan ycall methodes ely m3rofa gwa el notifier ygyb data for today
  }

 // btghyr el tarekh lma el user y3ml click 3la arrow left/right
  void _changeMonth(int delta) =>
      setState(() => _month = DateTime(_month.year, _month.month + delta));

  // bgyb el data we ahotha ala el screen 
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final month = _month;
    final overview = ref.watch(budgetOverviewProvider(month)); // el screen tet7adath lwhdha
    final data = overview.valueOrNull; // null if loading or error

  // screen skeleton: appbar, month header, list of budgets, add budget
    return Scaffold(
      appBar: AppBar(
        title: Text(t.budgets),
        actions: [
          IconButton(
            key: const Key('budgets-goals'),
            tooltip: t.goals,
            icon: const Icon(Icons.savings_outlined),
            onPressed: () => context.push(Routes.goals),
          ),
          IconButton(
            key: const Key('budgets-notifications'),
            tooltip: t.notificationSettings,
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => context.push(Routes.notificationSettings),
          ),
        ],
      ),
      floatingActionButton: data != null && !data.isEmpty && data.canAddMore
          ? FloatingActionButton.extended(
              key: const Key('budgets-fab'),
              onPressed: () => showBudgetEditor(context, overview: data),
              icon: const Icon(Icons.add),
              label: Text(t.addBudget),
            )
          : null,
      body: Column(
        children: [
          _MonthHeader(
            label: MaterialLocalizations.of(context).formatMonthYear(month),
            onPrevious: () => _changeMonth(-1),
            onNext: () => _changeMonth(1),
          ),
          // fill ba2y el screen 
          Expanded(
            child: overview.when( // when ashan el data async fa lazm at3mel ma3 el loading, error, data ashan mykonsh fe crash aw screen fdya
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => BudgetsErrorView(onRetry: () => retryBudgetOverview(ref)),
              data: (o) => _OverviewList(overview: o),
            ),
          ),
        ],
      ),
    );
  }
}

//stateless ashan mesh bykhzn ay haga 
class _MonthHeader extends StatelessWidget {
  const _MonthHeader({required this.label, required this.onPrevious, required this.onNext});

  final String label;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    // el ashom bttghyr automatically in Arabic (RTL).
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          IconButton(
            key: const Key('budgets-prev-month'),
            tooltip: t.previousMonth,
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Text(
              label,
              key: const Key('budgets-month'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          IconButton(
            key: const Key('budgets-next-month'),
            tooltip: t.nextMonth,
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

/// ashan lw albt el screen tkon responsive ala kol haga
/// One scrolling column on phones; on wide screens (tablet or landscape,
/// width > 600, Lecture 7)
///page content 
///we bystkhdm two columns on wide screens: summary and category list side by side.
class _OverviewList extends StatelessWidget {
  const _OverviewList({required this.overview});

  final BudgetOverview overview;

  static const wideBreakpoint = 600.0;
  static const _padding = EdgeInsets.fromLTRB(16, 4, 16, 96);

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final o = overview;

    final summary = <Widget>[
      if (o.isCurrentMonth) ...[
        _SafeToSpendCard(safe: o.safeToSpend),
        const SizedBox(height: 12),
        BudgetForecastCard(overview: o),
        if (o.isCurrentMonth) const SizedBox(height: 12),
      ],
      if (o.extraIncome.isNotEmpty) ...[
        _ExtraIncomeSection(overview: o),
        const SizedBox(height: 12),
      ],
      if (o.isEmpty) _EmptyState(onAdd: () => showBudgetEditor(context, overview: o)),
      if (!o.isEmpty) ...[
        if (o.alerts.isNotEmpty) ...[
          _AlertBanner(count: o.alerts.length),
          const SizedBox(height: 12),
        ],
        if (o.overall != null) ...[
          _BudgetTile(
            progress: o.overall!,
            title: t.overallBudget,
            icon: Icons.account_balance_wallet_outlined,
            onTap: () => showBudgetEditor(context, overview: o, existing: o.overall!.budget),
          ),
          const SizedBox(height: 16),
        ],
      ],
    ];

    final categories = <Widget>[
      if (o.categoryBudgets.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(t.categoryBudgets, style: Theme.of(context).textTheme.titleSmall),
        ),
      for (final p in o.categoryBudgets) ...[
        _BudgetTile(
          progress: p,
          title: budgetCategoryName(t, o.categoriesById[p.budget.categoryId]),
          icon: budgetIconFor(o.categoriesById[p.budget.categoryId]?.icon),
          onTap: () => context.push(Routes.budgetDetail(p.budget.id)),
        ),
        const SizedBox(height: 8),
      ],
    ];


  /// astkhdmna layout el screen tkon responsive ala kol haga
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= wideBreakpoint || o.isEmpty) {
          return ListView(padding: _padding, children: [...summary, ...categories]);
        }
        return Row(
          key: const Key('budgets-wide'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: ListView(padding: _padding, children: summary)),
            Expanded(child: ListView(padding: _padding, children: categories)),
          ],
        );
      },
    );
  }
}

//// Green card: by2oly a2dr asrf ad ehh per day until my allowance
///el card mesh byhsb haga hwa by3rd bs 
///we el logic byhsl fe budget_calculator.dart  
class _SafeToSpendCard extends StatelessWidget {
  const _SafeToSpendCard({required this.safe});

  final SafeToSpend? safe; // mmkn ykon null lw lma el data btgeb mn el logic layer msh ready lsa

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final s = safe;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: const Key('safe-to-spend'),
      elevation: 0,
      color: AppColors.mint,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radius)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: Colors.white),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.safeToSpendTitle, style: const TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: 6),
              if (s == null) // mfesh allowance data yet, so show a placeholder
                Text(t.safeToSpendNoAllowance)
              else ...[
                Text(
                  formatEgp(s.perDay, locale: locale), // el amount el user a2dr yst3mlh per day
                  key: const Key('safe-to-spend-amount'),
                  style: textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(s.isOverAllowance
                    ? t.safeToSpendOver(formatEgp(-s.available, locale: locale))
                    : t.safeToSpendDaysLeft(s.daysLeft)),
                if (s.upcomingBills > 0) 
                  Text(t.safeToSpendUpcomingBills(formatEgp(s.upcomingBills, locale: locale)),
                      key: const Key('safe-to-spend-bills')),
                if (s.extraIncome > 0) //dkhl zyada kkrt h3ml fe ehh 3shan el user y3rf el extra income elly 3ndo
                  Text(t.safeToSpendIncludesExtra(formatEgp(s.extraIncome, locale: locale)),
                      key: const Key('safe-to-spend-extra')),
                if (s.pendingIncome > 0) //dkhl zyada lsa mkrrtsh h3ml fe ehh
                  Text(t.safeToSpendPendingIncome(formatEgp(s.pendingIncome, locale: locale)),
                      key: const Key('safe-to-spend-pending'),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Text(t.safeToSpendExplained,
                    key: const Key('safe-to-spend-explained'),
                    style: const TextStyle(fontSize: 12)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Income that isn't the allowance. Undecided items come first and are
/// highlighted; tapping any item asks (again) how to use it.
/// ashan el user hwa ely y7dd ythsb fe el msrof wla yhoto fe buget tanya 
class _ExtraIncomeSection extends StatelessWidget {
  const _ExtraIncomeSection({required this.overview});

  final BudgetOverview overview;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final o = overview;
    return Column(
      key: const Key('extra-income'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(t.extraIncomeTitle, style: Theme.of(context).textTheme.titleSmall),
        ),
        for (final e in o.extraIncome) // el extra income elly msh 3ndo ay decision lsa
          Card(
            key: Key('extra-income-${e.transaction.id}'),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radius),
              side: BorderSide(
                color: e.isPending ? AppColors.amber : Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: ListTile(
              onTap: () => showIncomeDecision(context, overview: o, income: e),
              leading: Icon(budgetIconFor(o.categoriesById[e.transaction.categoryId]?.icon)),
              title: Text(
                extraIncomeName(t, o, e),
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text( //what is the status of the extra income 
                switch (e) {
                  ExtraIncome(isPending: true) => t.extraIncomePending,
                  ExtraIncome(countsTowardSafeToSpend: true) => t.extraIncomeCounted,
                  _ => t.extraIncomeToBudget(budgetCategoryName(t, o.categoriesById[e.categoryId])),
                },
                style: e.isPending ? const TextStyle(color: AppColors.amber) : null,
              ),
              trailing: Text('+${formatEgp(e.amount, locale: locale)}', // el mblgh bl 3omla 
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
      ],
    );
  }
}

///lma b3dy 80% mn el budget elly 3ndo el user by3ml warning
///we el 80% btthsb f el logic layer w el screen by3rdha bs
class _AlertBanner extends StatelessWidget {
  const _AlertBanner({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Container(
        key: const Key('budgets-alert'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.amber.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.amber),
            const SizedBox(width: 8),
            Expanded(child: Text(AppLocalizations.of(context).budgetsAttention(count))),
          ],
        ),
      );
}

//da el card ely lma bcreate budget byzhr
class _BudgetTile extends StatelessWidget {
  const _BudgetTile({
    required this.progress,
    required this.title,
    required this.icon,
    required this.onTap,
  });

  final BudgetProgress progress;
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final p = progress;
    String egp(num v) => formatEgp(v, locale: locale);

    final (color, status) = budgetStatusLook(context, p); //byrg3 el color w el status elly byzhr f el card based on the budget progress

    return Card(
      key: Key('budget-tile-${p.budget.id}'),
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        side: BorderSide(color: Theme.of(context).dividerTheme.color ?? AppColors.border),
      ),
      child: InkWell( //bkhly el card clickable
        borderRadius: BorderRadius.circular(AppTheme.radius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(title,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: p.ratio.clamp(0.0, 1.0), //clamp de bt5ly el value bt3 el progress bar ma tkonsh akbr mn 1 wla asghar mn 0 we el ratio bt3ml el masrof/limit ashan ashof el line hykon wa2f fen 
                minHeight: 8,
                color: color,
                backgroundColor: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 6),
              ///ashan el narrow phones screen fa bkhly el klam ynzl el str ely thto ashan myhslsh overflow
              ///we 3mltha wrap mesh row ashan ala el smmall screens mmkn t3ml overflow 
              ///lakn el wrap btnzl str gded
              Wrap( 
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                runSpacing: 2,
                children: [
                  Text(status, style: TextStyle(color: color, fontSize: 12)),
                  Text(t.budgetSpentOf(egp(p.spent), egp(p.limit)),
                      style: Theme.of(context).textTheme.bodySmall),
                  if (p.extra > 0)
                    Text(t.budgetIncludesExtra(egp(p.extra)),
                        style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

///byzhr lma mykonsh fe budget khals 
///ashan msbsh el shash fdya lw el user m3mlsh budget y3rf y3ml ehh
class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      key: const Key('budgets-empty'),
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 8),
      child: Column(
        children: [
          const Icon(Icons.pie_chart_outline, size: 56, color: AppColors.mint),
          const SizedBox(height: 12),
          Text(t.budgetsEmptyTitle,
              style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(t.budgetsEmptyBody,
              textAlign: TextAlign.center, style: const TextStyle(color: AppColors.grey)),
          const SizedBox(height: 20),
          FilledButton.icon(
            key: const Key('budgets-empty-add'),
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: Text(t.setBudget),
          ),
        ],
      ),
    );
  }
}

