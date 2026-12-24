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

class CategorySpendingList extends ConsumerWidget {
  const CategorySpendingList({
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

    final percentageFormat = NumberFormat.percentPattern(locale)
      ..maximumFractionDigits = 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.reportSpendingBreakdown,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: report.categorySpending.isEmpty
                ? Text(
                    t.reportNoExpenses,
                    textAlign: TextAlign.center,
                  )
                : Column(
                    children: [
                      for (final spending in report.categorySpending)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 10,
                          ),
                          child: Builder(
                            builder: (context) {
                              final category = categories[spending.categoryId];

                              final categoryName = spending.categoryId == null
                                  ? t.reportUncategorized
                                  : category == null
                                      ? t.reportUnknownCategory
                                      : categoryLabel(t, category);

                              final percentage = spending.percentageOf(
                                report.totalExpensesInPiasters,
                              );

                              final progress =
                                  (percentage / 100).clamp(0.0, 1.0).toDouble();

                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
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
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          categoryName,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Wrap(
                                          spacing: 12,
                                          runSpacing: 4,
                                          children: [
                                            Text(
                                              formatEgp(
                                                spending.amount,
                                                locale: locale,
                                              ),
                                            ),
                                            Text(
                                              percentageFormat.format(
                                                percentage / 100,
                                              ),
                                              style: theme.textTheme.bodySmall,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        LinearProgressIndicator(
                                          value: progress,
                                          minHeight: 7,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          color: AppColors.mint,
                                          backgroundColor: theme.colorScheme
                                              .surfaceContainerHighest,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}
