import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/money.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../categories/ui/category_labels.dart';
import '../../../transactions/logic/transaction_providers.dart';
import '../../data/report_models.dart';
import 'chart_colors.dart';

class CategoryDonutChart extends ConsumerStatefulWidget {
  const CategoryDonutChart({
    super.key,
    required this.report,
  });

  final MonthlyReport report;

  @override
  ConsumerState<CategoryDonutChart> createState() => _CategoryDonutChartState();
}

class _CategoryDonutChartState extends ConsumerState<CategoryDonutChart> {
  int _selectedIndex = -1;

  @override
  void didUpdateWidget(
    covariant CategoryDonutChart oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.report != widget.report) {
      _selectedIndex = -1;
    }
  }

  void _selectCategory(int index) {
    setState(() {
      _selectedIndex = _selectedIndex == index ? -1 : index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    final report = widget.report;

    final categories = ref.watch(categoriesByIdProvider);

    final spending = report.categorySpending
        .where((item) => item.amountInPiasters > 0)
        .toList();

    // One distinct colour per slice, so no two categories look the same.
    final colors = ReportChartColors.forCategories(
      spending.map((item) => item.categoryId),
    );

    final percentageFormat = NumberFormat.percentPattern(locale)
      ..maximumFractionDigits = 1;

    String categoryName(String? categoryId) {
      if (categoryId == null) {
        return t.reportUncategorized;
      }

      final category = categories[categoryId];

      return category == null
          ? t.reportUnknownCategory
          : categoryLabel(t, category);
    }

    final hasSelection =
        _selectedIndex >= 0 && _selectedIndex < spending.length;

    final selected = hasSelection ? spending[_selectedIndex] : null;

    final centerLabel = selected == null
        ? t.reportTotalExpenses
        : categoryName(selected.categoryId);

    final centerAmount = selected?.amount ?? report.totalExpenses;

    final centerPercentage = selected == null
        ? 100.0
        : selected.percentageOf(
            report.totalExpensesInPiasters,
          );

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              t.reportCategoryChart,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            if (spending.isEmpty || report.totalExpensesInPiasters <= 0)
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 32,
                ),
                child: Center(
                  child: Text(t.reportNoExpenses),
                ),
              )
            else ...[
              LayoutBuilder(
                builder: (context, constraints) {
                  final size =
                      constraints.maxWidth.clamp(0.0, 260.0).toDouble();

                  final centerRadius = size * 0.29;
                  final sectionRadius = size * 0.16;

                  return Center(
                    child: SizedBox(
                      width: size,
                      height: size,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          PieChart(
                            PieChartData(
                              startDegreeOffset: -90,
                              centerSpaceRadius: centerRadius,
                              sectionsSpace: spending.length > 1 ? 2 : 0,
                              borderData: FlBorderData(
                                show: false,
                              ),
                              pieTouchData: PieTouchData(
                                touchCallback: (event, response) {
                                  if (event is! FlTapUpEvent) {
                                    return;
                                  }

                                  final index = response
                                      ?.touchedSection?.touchedSectionIndex;

                                  if (index != null &&
                                      index >= 0 &&
                                      index < spending.length) {
                                    _selectCategory(index);
                                  }
                                },
                              ),
                              sections: [
                                for (int i = 0; i < spending.length; i++)
                                  PieChartSectionData(
                                    value: spending[i].amount,
                                    color: colors[spending[i].categoryId]!
                                        .withValues(
                                      alpha:
                                          !hasSelection || _selectedIndex == i
                                              ? 1.0
                                              : 0.35,
                                    ),
                                    radius: _selectedIndex == i
                                        ? sectionRadius + 8
                                        : sectionRadius,
                                    showTitle: false,
                                  ),
                              ],
                            ),
                            duration: const Duration(
                              milliseconds: 250,
                            ),
                          ),
                          IgnorePointer(
                            child: SizedBox(
                              width: centerRadius * 1.9,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    centerLabel,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 6),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      formatEgp(
                                        centerAmount,
                                        locale: locale,
                                      ),
                                      key: const Key(
                                        'donut-center-amount',
                                      ),
                                      style:
                                          theme.textTheme.titleLarge?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    percentageFormat.format(
                                      centerPercentage / 100,
                                    ),
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              for (int i = 0; i < spending.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Material(
                    color: _selectedIndex == i
                        ? theme.colorScheme.primary.withValues(alpha: 0.08)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                    child: InkWell(
                      key: ValueKey(
                        'donut-category-${spending[i].categoryId}',
                      ),
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                      onTap: () => _selectCategory(i),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Row(
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: colors[spending[i].categoryId],
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    categoryName(
                                      spending[i].categoryId,
                                    ),
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    formatEgp(
                                      spending[i].amount,
                                      locale: locale,
                                    ),
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              percentageFormat.format(
                                spending[i].percentageOf(
                                      report.totalExpensesInPiasters,
                                    ) /
                                    100,
                              ),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
