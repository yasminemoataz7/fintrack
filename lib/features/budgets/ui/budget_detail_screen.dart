import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/error_snackbar.dart';
import '../../../l10n/app_localizations.dart';
import '../../transactions/data/transaction_models.dart';
import '../logic/budget_calculator.dart';
import '../logic/budget_providers.dart';
import 'budget_editor_sheet.dart';
import 'budget_icons.dart';
import 'budget_widgets.dart';

/// One category budget in detail (M3): how much is spent and left, the
/// 80% / 100% alert, the daily pace, extra income put toward it and the
/// transactions behind the number. Route: /budgets/:budgetId.
class BudgetDetailScreen extends ConsumerWidget {
  const BudgetDetailScreen({super.key, required this.budgetId});

  final String budgetId;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    if (!await confirmDeleteBudget(context)) return;
    try {
      await ref.read(budgetRepositoryProvider).deleteBudget(budgetId);
      if (context.mounted) _leave(context);
    } catch (_) {
      if (context.mounted) {
        showErrorSnackBar(context, AppLocalizations.of(context).budgetSaveError);
      }
    }
  }

  void _leave(BuildContext context) =>
      context.canPop() ? context.pop() : context.go(Routes.budgets);

  /// The "you'll go over" warning comes from M5's forecast for this budget's
  /// category. While it loads, or when it has too little data, no warning.
  bool _willGoOver(WidgetRef ref, BudgetDetail d) {
    if (d.pace == null) return false; // only the current month
    final forecast = ref.watch(budgetForecastProvider((
      month: d.budget.month,
      categoryId: d.budget.categoryId,
      limit: d.progress.limit,
    )));
    return willGoOverBudget(d.progress, forecast.valueOrNull);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final detail = ref.watch(budgetDetailProvider(budgetId));
    final d = detail.valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(d == null
            ? t.budgets
            : d.budget.isOverall
                ? t.overallBudget
                : d.category?.name ?? t.deletedCategory),
        actions: [
          if (d != null) ...[
            IconButton(
              key: const Key('budget-detail-edit'),
              tooltip: t.editBudget,
              icon: const Icon(Icons.edit_outlined),
              // Delete lives in the app bar here, so the sheet hides its own.
              onPressed: () => showBudgetEditor(context,
                  overview: d.overview, existing: d.budget, allowDelete: false),
            ),
            IconButton(
              key: const Key('budget-detail-delete'),
              tooltip: t.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(context, ref),
            ),
          ],
        ],
      ),
      body: detail.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => BudgetsErrorView(onRetry: () => retryBudgetOverview(ref)),
        data: (d) => d == null
            ? _NotFound(onBack: () => _leave(context))
            : _DetailBody(detail: d, willGoOver: _willGoOver(ref, d)),
      ),
    );
  }
}

/// One column on phones; summary and transactions side by side when wider
/// than 600 px (tablet or landscape), like the overview.
class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.detail, required this.willGoOver});

  final BudgetDetail detail;
  final bool willGoOver;

  static const _padding = EdgeInsets.fromLTRB(16, 8, 16, 32);

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final d = detail;
    final p = d.progress;

    final summary = <Widget>[
      _SummaryCard(detail: d),
      if (p.status != BudgetStatus.ok) ...[
        const SizedBox(height: 12),
        _AlertBanner(progress: p),
      ],
      if (d.pace != null) ...[
        const SizedBox(height: 12),
        _PaceCard(pace: d.pace!, willGoOver: willGoOver),
      ],
      if (d.extraIncome.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(t.extraIncomeTitle, style: Theme.of(context).textTheme.titleSmall),
        for (final e in d.extraIncome)
          ListTile(
            key: Key('budget-detail-income-${e.transaction.id}'),
            contentPadding: EdgeInsets.zero,
            leading: Icon(budgetIconFor(d.overview.categoriesById[e.transaction.categoryId]?.icon)),
            title: Text(d.overview.categoriesById[e.transaction.categoryId]?.name ??
                e.transaction.note ??
                t.incomeFallbackName),
            subtitle: Text(MaterialLocalizations.of(context)
                .formatShortMonthDay(e.transaction.occurredAt)),
            trailing: Text('+${formatEgp(e.amount, locale: locale)}',
                style: const TextStyle(color: AppColors.mint, fontWeight: FontWeight.w600)),
          ),
      ],
    ];

    final transactions = <Widget>[
      Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(t.budgetTransactions, style: Theme.of(context).textTheme.titleSmall),
      ),
      if (d.transactions.isEmpty)
        Padding(
          key: const Key('budget-detail-no-txns'),
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Text(t.budgetNoTransactions, textAlign: TextAlign.center),
        ),
      for (final tx in d.transactions) _TransactionTile(transaction: tx, detail: d),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= 600) {
          return ListView(
            padding: _padding,
            children: [...summary, const SizedBox(height: 20), ...transactions],
          );
        }
        return Row(
          key: const Key('budget-detail-wide'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: ListView(padding: _padding, children: summary)),
            Expanded(child: ListView(padding: _padding, children: transactions)),
          ],
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.detail});

  final BudgetDetail detail;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final textTheme = Theme.of(context).textTheme;
    final p = detail.progress;
    final (color, status) = budgetStatusLook(context, p);
    String egp(num v) => formatEgp(v, locale: locale);

    return Card(
      key: const Key('budget-detail-summary'),
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        side: BorderSide(color: Theme.of(context).dividerTheme.color ?? AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(detail.budget.isOverall
                  ? Icons.account_balance_wallet_outlined
                  : budgetIconFor(detail.category?.icon)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  MaterialLocalizations.of(context).formatMonthYear(detail.budget.month),
                  style: textTheme.titleSmall,
                ),
              ),
            ]),
            const SizedBox(height: 12),
            Text(
              egp(p.spent),
              key: const Key('budget-detail-spent'),
              style: textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(t.budgetDetailOf(egp(p.limit)), key: const Key('budget-detail-limit')),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: p.ratio.clamp(0.0, 1.0),
              minHeight: 10,
              color: color,
              backgroundColor: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(5),
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              children: [
                Text(status, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
                if (p.extra > 0) Text(t.budgetIncludesExtra(egp(p.extra)), style: textTheme.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The 80% / 100% alert, spelled out.
class _AlertBanner extends StatelessWidget {
  const _AlertBanner({required this.progress});

  final BudgetProgress progress;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final p = progress;
    final over = p.status == BudgetStatus.exceeded;
    final color = over ? Theme.of(context).colorScheme.error : AppColors.amber;
    return Container(
      key: const Key('budget-detail-alert'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Row(children: [
        Icon(over ? Icons.error_outline : Icons.warning_amber_rounded, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(over
              ? t.budgetDetailOver(formatEgp(-p.remaining, locale: locale))
              : t.budgetDetailWarning((p.ratio * 100).floor())),
        ),
      ]),
    );
  }
}

class _PaceCard extends StatelessWidget {
  const _PaceCard({required this.pace, required this.willGoOver});

  final BudgetPace pace;
  final bool willGoOver;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Row(
      key: const Key('budget-detail-pace'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.calendar_today_outlined, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(pace.perDay > 0
                  ? t.budgetPacePerDay(formatEgp(pace.perDay, locale: locale), pace.daysLeft)
                  : t.budgetPaceNone),
              if (willGoOver)
                Text(
                  t.budgetPaceWillExceed,
                  key: const Key('budget-detail-projection'),
                  style: const TextStyle(color: AppColors.amber),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({required this.transaction, required this.detail});

  final AppTransaction transaction;
  final BudgetDetail detail;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final tx = transaction;
    final category = detail.overview.categoriesById[tx.categoryId];
    final date = MaterialLocalizations.of(context).formatShortMonthDay(tx.occurredAt);
    return ListTile(
      key: Key('budget-txn-${tx.id}'),
      contentPadding: EdgeInsets.zero,
      leading: Icon(budgetIconFor(category?.icon)),
      title: Text(tx.note ?? tx.merchant ?? category?.name ?? t.deletedCategory,
          overflow: TextOverflow.ellipsis),
      // The overall budget mixes categories, so name the category there.
      subtitle: Text(detail.budget.isOverall && category != null ? '$date · ${category.name}' : date),
      trailing: Text('−${formatEgp(tx.amount, locale: locale)}',
          style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Center(
      key: const Key('budget-detail-not-found'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off, size: 48),
            const SizedBox(height: 12),
            Text(t.budgetNotFound, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onBack, child: Text(t.backToBudgets)),
          ],
        ),
      ),
    );
  }
}
