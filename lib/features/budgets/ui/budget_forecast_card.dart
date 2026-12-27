import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../reports/logic/spending_forecast.dart';
import '../logic/budget_calculator.dart';
import '../logic/budget_providers.dart';

/// How this month is expected to end, next to the overall budget (M3 screen,
/// M5's numbers: SpendingForecast.forMonth). Shown for the current month only.
/// While loading, or if the forecast can't be read, nothing is shown: the
/// forecast is extra information, the budgets below it are what matters.
class BudgetForecastCard extends ConsumerWidget {
  const BudgetForecastCard({super.key, required this.overview});

  final BudgetOverview overview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!overview.isCurrentMonth) return const SizedBox.shrink();

    final forecast = ref
        .watch(budgetForecastProvider((
          month: overview.month,
          categoryId: null, // all spending
          limit: overview.overall?.limit,
        )))
        .valueOrNull;
    if (forecast == null) return const SizedBox.shrink();

    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    return Card(
      key: const Key('budget-forecast-card'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.insights_outlined, color: AppColors.mint),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    t.budgetForecastTitle,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (forecast.hasProjection) ...[
              Text(t.reportForecastEstimated, style: muted),
              const SizedBox(height: 4),
              Text(
                formatEgp(forecast.projected!, locale: locale),
                key: const Key('budget-forecast-projected'),
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              _BudgetLine(difference: forecast.budgetDifference),
              const SizedBox(height: 8),
            ] else ...[
              Text(
                t.reportForecastNotEnoughDays(SpendingForecast.minHistoryDays),
                key: const Key('budget-forecast-insufficient'),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              '${t.reportForecastSpentSoFar(formatEgp(forecast.spent, locale: locale))}'
              ' · ${t.reportForecastDaysLeft(forecast.daysRemaining)}',
              key: const Key('budget-forecast-spent'),
              style: muted,
            ),
            if (forecast.dailyRate != null)
              Text(
                t.reportForecastBasis(
                  formatEgp(forecast.dailyRate!, locale: locale),
                  forecast.historyDays,
                ),
                style: muted,
              ),
            const SizedBox(height: 8),
            Text(t.reportForecastDisclaimer, style: muted),
          ],
        ),
      ),
    );
  }
}

/// "X over budget" / "X under budget" / "Exactly on budget". Nothing when the
/// month has no overall budget.
class _BudgetLine extends StatelessWidget {
  const _BudgetLine({required this.difference});

  /// Projected minus budget: positive = expected overspend.
  final double? difference;

  @override
  Widget build(BuildContext context) {
    final value = difference;
    if (value == null) return const SizedBox.shrink();

    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    final String text;
    final Color color;
    final IconData icon;
    if (value > 0) {
      text = t.reportForecastOverBudget(formatEgp(value, locale: locale));
      color = Theme.of(context).colorScheme.error;
      icon = Icons.trending_up;
    } else if (value < 0) {
      text = t.reportForecastUnderBudget(formatEgp(-value, locale: locale));
      color = AppColors.mint;
      icon = Icons.check_circle_outline;
    } else {
      text = t.reportForecastOnBudget;
      color = AppColors.amber;
      icon = Icons.horizontal_rule;
    }

    return Padding(
      key: const Key('budget-forecast-budget'),
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
