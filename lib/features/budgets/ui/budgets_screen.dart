import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../l10n/app_localizations.dart';
import '../data/budget_models.dart';
import '../logic/budget_calculator.dart';
import '../logic/budget_providers.dart';
import 'budget_editor_sheet.dart';
import 'budget_icons.dart';
import 'income_decision_sheet.dart';

/// Budgets tab (M3): safe-to-spend, overall budget and category budgets for
/// one month, with 80% / 100% warnings.
///
/// The selected month is ephemeral UI state: only this screen uses it, so it
/// lives here with setState instead of in a global provider (Lecture 6).
class BudgetsScreen extends ConsumerStatefulWidget {
  const BudgetsScreen({super.key});

  @override
  ConsumerState<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends ConsumerState<BudgetsScreen> {
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    _month = monthOf(ref.read(budgetClockProvider)());
  }

  void _changeMonth(int delta) =>
      setState(() => _month = DateTime(_month.year, _month.month + delta));

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final month = _month;
    final overview = ref.watch(budgetOverviewProvider(month));
    final data = overview.valueOrNull;

    return Scaffold(
      appBar: AppBar(title: Text(t.budgets)),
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
          Expanded(
            child: overview.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => _ErrorState(onRetry: () => retryBudgetOverview(ref)),
              data: (o) => _OverviewList(overview: o),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({required this.label, required this.onPrevious, required this.onNext});

  final String label;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    // chevron_left/right are mirrored automatically in Arabic (RTL).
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

/// One scrolling column on phones; on wide screens (tablet or landscape,
/// width > 600, Lecture 7) the summary and the category list sit side by side.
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
          title: o.categoriesById[p.budget.categoryId]?.name ?? t.deletedCategory,
          icon: budgetIconFor(o.categoriesById[p.budget.categoryId]?.icon),
          onTap: () => showBudgetEditor(context, overview: o, existing: p.budget),
        ),
        const SizedBox(height: 8),
      ],
    ];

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

class _SafeToSpendCard extends StatelessWidget {
  const _SafeToSpendCard({required this.safe});

  final SafeToSpend? safe;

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
              if (s == null)
                Text(t.safeToSpendNoAllowance)
              else ...[
                Text(
                  formatEgp(s.perDay, locale: locale),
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
                if (s.extraIncome > 0)
                  Text(t.safeToSpendIncludesExtra(formatEgp(s.extraIncome, locale: locale)),
                      key: const Key('safe-to-spend-extra')),
                if (s.pendingIncome > 0)
                  Text(t.safeToSpendPendingIncome(formatEgp(s.pendingIncome, locale: locale)),
                      key: const Key('safe-to-spend-pending'),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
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
        for (final e in o.extraIncome)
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
                o.categoriesById[e.transaction.categoryId]?.name ??
                    e.transaction.note ??
                    t.incomeFallbackName,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                switch (e) {
                  ExtraIncome(isPending: true) => t.extraIncomePending,
                  ExtraIncome(countsTowardSafeToSpend: true) => t.extraIncomeCounted,
                  _ => t.extraIncomeToBudget(o.categoriesById[e.categoryId]?.name ?? t.deletedCategory),
                },
                style: e.isPending ? const TextStyle(color: AppColors.amber) : null,
              ),
              trailing: Text('+${formatEgp(e.amount, locale: locale)}',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
      ],
    );
  }
}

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
    final scheme = Theme.of(context).colorScheme;
    final p = progress;
    String egp(num v) => formatEgp(v, locale: locale);

    final (color, status) = switch (p.status) {
      BudgetStatus.ok => (AppColors.mint, t.budgetLeft(egp(p.remaining))),
      BudgetStatus.warning =>
        (AppColors.amber, t.budgetWarning((p.ratio * 100).floor(), egp(p.remaining))),
      BudgetStatus.exceeded => (scheme.error, t.budgetOver(egp(-p.remaining))),
    };

    return Card(
      key: Key('budget-tile-${p.budget.id}'),
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        side: BorderSide(color: Theme.of(context).dividerTheme.color ?? AppColors.border),
      ),
      child: InkWell(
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
                value: p.ratio.clamp(0.0, 1.0),
                minHeight: 8,
                color: color,
                backgroundColor: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 6),
              // Wrap, not Row: on narrow phones the amount moves to the next
              // line instead of overflowing.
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

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Center(
      key: const Key('budgets-error'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_outlined, size: 48, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 12),
            Text(t.budgetsLoadError, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(
              key: const Key('budgets-retry'),
              onPressed: onRetry,
              child: Text(t.tryAgain),
            ),
          ],
        ),
      ),
    );
  }
}
