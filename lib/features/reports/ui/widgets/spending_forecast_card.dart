import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/load_error_view.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../budgets/logic/budget_providers.dart';
import '../../data/forecast_models.dart';
import '../../logic/forecast_providers.dart';
import '../../logic/report_providers.dart';
import '../../logic/spending_forecast.dart';
import '../charts/chart_colors.dart';

/// The Reports forecast section: how this month is expected to end, and
/// what next month is expected to cost. Shown for the current month only.
class SpendingForecastCard extends ConsumerWidget {
  const SpendingForecastCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);

    final current = ref.watch(currentMonthForecastProvider);
    final next = ref.watch(nextMonthForecastProvider);

    Widget body;
    if (current.hasError || next.hasError) {
      body = LoadErrorView(
        retryKey: const Key('forecast-retry'),
        message: t.reportLoadError,
        onRetry: () {
          ref.invalidate(reportTransactionsProvider);
          ref.invalidate(budgetsProvider);
        },
      );
    } else if (!current.hasValue || !next.hasValue) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CurrentMonth(forecast: current.requireValue),
          const Divider(height: 32),
          _NextMonth(forecast: next.requireValue),
          const SizedBox(height: 12),
          Text(
            t.reportForecastDisclaimer,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      );
    }

    return Card(
      key: const Key('forecast-card'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.insights_outlined, color: AppColors.mint),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    t.reportForecastTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            body,
          ],
        ),
      ),
    );
  }
}

class _CurrentMonth extends StatelessWidget {
  const _CurrentMonth({required this.forecast});

  final SpendingForecastResult forecast;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.reportForecastThisMonth, style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        if (forecast.hasProjection) ...[
          Text(t.reportForecastEstimated, style: muted),
          const SizedBox(height: 4),
          Text(
            formatEgp(forecast.projected!, locale: locale),
            key: const Key('forecast-projected'),
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          _BudgetLine(
            key: const Key('forecast-budget'),
            difference: forecast.budgetDifference,
          ),
          const SizedBox(height: 8),
        ] else ...[
          Text(
            t.reportForecastNotEnoughDays(SpendingForecast.minHistoryDays),
            key: const Key('forecast-insufficient'),
          ),
          const SizedBox(height: 8),
        ],
        Text(
          '${t.reportForecastSpentSoFar(formatEgp(forecast.spent, locale: locale))}'
          ' · ${t.reportForecastDaysLeft(forecast.daysRemaining)}',
          key: const Key('forecast-spent'),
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
      ],
    );
  }
}

class _NextMonth extends StatelessWidget {
  const _NextMonth({required this.forecast});

  final NextMonthForecastResult forecast;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    final monthName = DateFormat.yMMMM(locale).format(forecast.month);
    final separator = locale.startsWith('ar') ? '، ' : ', ';
    final historyNames = forecast.history
        .map((m) => DateFormat.MMM(locale).format(m.month))
        .join(separator);

    return Column(
      key: const Key('forecast-next-month'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.reportForecastNextMonth(monthName),
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        if (forecast.hasProjection) ...[
          Text(
            formatEgp(forecast.projected!, locale: locale),
            key: const Key('forecast-next-projected'),
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          _BudgetLine(
            key: const Key('forecast-next-budget'),
            difference: forecast.budgetDifference,
          ),
          const SizedBox(height: 4),
          Text(t.reportForecastNextMonthBasis(historyNames), style: muted),
        ] else
          Text(
            t.reportForecastNotEnoughMonths(
                SpendingForecast.nextMonthMinMonths),
            key: const Key('forecast-next-insufficient'),
          ),
      ],
    );
  }
}

/// "700 EGP over budget" / "800 EGP under budget"; nothing without a budget.
class _BudgetLine extends StatelessWidget {
  const _BudgetLine({super.key, required this.difference});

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
      color = ReportChartColors.expense;
      icon = Icons.trending_up;
    } else if (value < 0) {
      text = t.reportForecastUnderBudget(formatEgp(-value, locale: locale));
      color = ReportChartColors.income;
      icon = Icons.check_circle_outline;
    } else {
      text = t.reportForecastOnBudget;
      color = AppColors.amber;
      icon = Icons.horizontal_rule;
    }

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
