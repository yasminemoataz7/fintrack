import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/utils/money.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../transactions/logic/transaction_providers.dart';
import '../../data/report_models.dart';
import '../../logic/chart_providers.dart';
import 'chart_colors.dart';
import 'chart_utils.dart';

class MonthlyComparisonChart extends ConsumerWidget {
  const MonthlyComparisonChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);

    final comparisonAsync = ref.watch(
      monthlyComparisonProvider,
    );

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              t.reportMonthlyComparison,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              t.reportLastSixMonths,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            comparisonAsync.when(
              loading: () => const SizedBox(
                height: 180,
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (error, stackTrace) => Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 24,
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.cloud_off_outlined,
                      size: 32,
                      color: theme.colorScheme.error,
                    ),
                    const SizedBox(height: 12),
                    Text(t.reportLoadError),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      key: const Key('comparison-retry'),
                      onPressed: () {
                        final months = ref.read(
                          comparisonMonthsProvider,
                        );

                        for (final month in months) {
                          ref.invalidate(
                            monthTransactionsProvider(month),
                          );
                        }
                      },
                      child: Text(t.tryAgain),
                    ),
                  ],
                ),
              ),
              data: (reports) => _buildChart(
                context,
                reports,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChart(
    BuildContext context,
    List<MonthlyReport> reports,
  ) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);

    final locale = Localizations.localeOf(context).toLanguageTag();

    final compactFormat = NumberFormat.compact(locale: locale);

    final hasData = reports.any(
      (report) =>
          report.totalIncomeInPiasters > 0 ||
          report.totalExpensesInPiasters > 0,
    );

    if (!hasData) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: Text(t.reportNoChartData),
        ),
      );
    }

    final highestAmount = reports.fold<double>(
      0,
      (highest, report) => math.max(
        highest,
        math.max(
          report.totalIncome,
          report.totalExpenses,
        ),
      ),
    );

    final interval = calculateChartInterval(highestAmount);

    final maxY = math.max(
      interval,
      (highestAmount / interval).ceil() * interval,
    );

    final axisStyle = theme.textTheme.bodySmall?.copyWith(
      fontSize: 10,
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Column(
      children: [
        SizedBox(
          height: 240,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              minY: 0,
              maxY: maxY,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: interval,
                getDrawingHorizontalLine: (value) {
                  return FlLine(
                    color: theme.colorScheme.outline.withValues(alpha: 0.15),
                    strokeWidth: 1,
                    dashArray: [4, 4],
                  );
                },
              ),
              borderData: FlBorderData(
                show: false,
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 42,
                    interval: interval,
                    getTitlesWidget: (value, meta) {
                      return SideTitleWidget(
                        meta: meta,
                        space: 6,
                        child: Text(
                          compactFormat.format(value),
                          style: axisStyle,
                        ),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    interval: 1,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();

                      if (index < 0 || index >= reports.length) {
                        return const SizedBox.shrink();
                      }

                      return SideTitleWidget(
                        meta: meta,
                        space: 8,
                        child: Text(
                          DateFormat.MMM(locale).format(
                            reports[index].month,
                          ),
                          style: axisStyle,
                        ),
                      );
                    },
                  ),
                ),
              ),
              barGroups: [
                for (int i = 0; i < reports.length; i++)
                  BarChartGroupData(
                    x: i,
                    barsSpace: 3,
                    barRods: [
                      BarChartRodData(
                        toY: reports[i].totalIncome,
                        color: ReportChartColors.income,
                        width: 10,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4),
                        ),
                      ),
                      BarChartRodData(
                        toY: reports[i].totalExpenses,
                        color: ReportChartColors.expense,
                        width: 10,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4),
                        ),
                      ),
                    ],
                  ),
              ],
              barTouchData: BarTouchData(
                enabled: true,
                handleBuiltInTouches: true,
                touchTooltipData: BarTouchTooltipData(
                  fitInsideHorizontally: true,
                  fitInsideVertically: true,
                  getTooltipColor: (group) {
                    return theme.colorScheme.inverseSurface;
                  },
                  getTooltipItem: (
                    group,
                    groupIndex,
                    rod,
                    rodIndex,
                  ) {
                    final report = reports[group.x];

                    final monthLabel = DateFormat.yMMMM(locale).format(
                      report.month,
                    );

                    final typeLabel = rodIndex == 0
                        ? t.reportTotalIncome
                        : t.reportTotalExpenses;

                    return BarTooltipItem(
                      '$monthLabel\n'
                      '$typeLabel\n'
                      '${formatEgp(rod.toY, locale: locale)}',
                      TextStyle(
                        color: theme.colorScheme.onInverseSurface,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    );
                  },
                ),
              ),
            ),
            duration: const Duration(milliseconds: 250),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 20,
          runSpacing: 8,
          children: [
            _buildLegend(
              context,
              ReportChartColors.income,
              t.reportTotalIncome,
            ),
            _buildLegend(
              context,
              ReportChartColors.expense,
              t.reportTotalExpenses,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLegend(
    BuildContext context,
    Color color,
    String label,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
