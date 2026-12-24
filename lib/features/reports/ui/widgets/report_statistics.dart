import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/money.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../categories/ui/category_icons.dart';
import '../../../categories/ui/category_labels.dart';
import '../../../transactions/logic/transaction_providers.dart';
import '../../data/report_models.dart';
import 'financial_stat_card.dart';

class ReportStatistics extends ConsumerWidget {
  const ReportStatistics({
    super.key,
    required this.report,
  });

  final MonthlyReport report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    final categories = ref.watch(categoriesByIdProvider);
    final topCategory = report.topCategory;

    final category = categories[topCategory?.categoryId];

    final topCategoryName = topCategory == null
        ? t.reportNotAvailable
        : topCategory.categoryId == null
            ? t.reportUncategorized
            : category == null
                ? t.reportUnknownCategory
                : categoryLabel(t, category);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.reportMonthlyStatistics,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: FinancialStatCard(
                label: t.reportTransactionCount,
                value: NumberFormat.decimalPattern(locale).format(
                  report.transactionCount,
                ),
                icon: Icons.receipt_long_outlined,
                color: AppColors.mint,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FinancialStatCard(
                label: t.reportAverageExpense,
                value: report.expenseCount == 0
                    ? t.reportNotAvailable
                    : formatEgp(
                        report.averageExpense,
                        locale: locale,
                      ),
                icon: Icons.calculate_outlined,
                color: AppColors.mint,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.reportTopCategory,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                if (topCategory == null)
                  Text(t.reportNotAvailable)
                else
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.mint.withValues(
                            alpha: 0.12,
                          ),
                          borderRadius: BorderRadius.circular(
                            AppTheme.radius,
                          ),
                        ),
                        child: Icon(
                          categoryIcon(category?.icon),
                          color: AppColors.mint,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              topCategoryName,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              formatEgp(
                                topCategory.amount,
                                locale: locale,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
