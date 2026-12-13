import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/money.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/report_models.dart';
import 'financial_stat_card.dart';

class FinancialSummary extends StatelessWidget {
  const FinancialSummary({
    super.key,
    required this.report,
  });

  final MonthlyReport report;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    final isNegative = report.netIncome < 0;

    final netColor = isNegative ? theme.colorScheme.error : AppColors.mint;

    final savingsRate = report.savingsRate;

    final savingsText = savingsRate == null
        ? t.reportNotAvailable
        : NumberFormat.percentPattern(locale).format(
            savingsRate / 100,
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          margin: EdgeInsets.zero,
          color: netColor.withValues(alpha: 0.12),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        t.reportNetIncome,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    Icon(
                      Icons.account_balance_wallet_outlined,
                      color: netColor,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  formatEgp(report.netIncome, locale: locale),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: isNegative
                        ? theme.colorScheme.error
                        : theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.savings_outlined,
                      color: netColor,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(t.reportSavingsRate),
                    ),
                    Text(
                      savingsText,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: FinancialStatCard(
                label: t.reportTotalIncome,
                value: formatEgp(
                  report.totalIncome,
                  locale: locale,
                ),
                icon: Icons.arrow_downward,
                color: AppColors.mint,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FinancialStatCard(
                label: t.reportTotalExpenses,
                value: formatEgp(
                  report.totalExpenses,
                  locale: locale,
                ),
                icon: Icons.arrow_upward,
                color: theme.colorScheme.error,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
