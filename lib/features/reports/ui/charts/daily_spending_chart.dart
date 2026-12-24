import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/utils/money.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/report_models.dart';
import 'chart_colors.dart';
import 'chart_utils.dart';

class DailySpendingChart extends StatelessWidget {
  const DailySpendingChart({
    super.key,
    required this.report,
    this.expectedDailyRate,
    this.unusualDays = const {},
  });

  final MonthlyReport report;

  /// Days of the month (1–31) flagged as unusual spending; drawn as larger
  /// red dots.
  final Set<int> unusualDays;

  /// Expected spending per day for the rest of the month (EGP), from the
  /// spending forecast. When set, a dashed line shows it after today.
  final double? expectedDailyRate;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);

    final locale = Localizations.localeOf(context).toLanguageTag();

    final numberFormat = NumberFormat.decimalPattern(locale);

    final compactFormat = NumberFormat.compact(locale: locale);

    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final dailySpending = report.dailySpending
        .where((item) => !item.date.isAfter(today))
        .toList();

    final hasSpending = dailySpending.any(
      (item) => item.amountInPiasters > 0,
    );

    final highestAmount = dailySpending.fold<double>(
      0,
      (highest, item) => math.max(
        highest,
        item.amount,
      ),
    );

    final daysInMonth = report.dailySpending.length;

    final lastActualDay =
        dailySpending.isEmpty ? 1 : dailySpending.last.date.day;

    final rate = expectedDailyRate;

    final showExpected =
        rate != null && hasSpending && lastActualDay < daysInMonth;

    final highestShown =
        showExpected ? math.max(highestAmount, rate) : highestAmount;

    final interval = calculateChartInterval(highestShown);

    final maxY = math.max(
      interval,
      (highestShown / interval).ceil() * interval,
    );

    final spots = dailySpending.map((item) {
      return FlSpot(
        item.date.day.toDouble(),
        item.amount,
      );
    }).toList();

    final lastDay = showExpected ? daysInMonth : lastActualDay;

    final expectedColor = theme.colorScheme.onSurfaceVariant;

    final expectedSpots = showExpected
        ? [
            for (var day = lastActualDay; day <= daysInMonth; day++)
              FlSpot(day.toDouble(), rate),
          ]
        : const <FlSpot>[];

    final maxX = math.max(2, lastDay).toDouble();

    final chartColor = ReportChartColors.dailySpending;

    final axisStyle = theme.textTheme.bodySmall?.copyWith(
      fontSize: 10,
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              t.reportDailySpending,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            if (!hasSpending)
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 32,
                ),
                child: Center(
                  child: Text(t.reportNoExpenses),
                ),
              )
            else ...[
              SizedBox(
                height: 230,
                child: LineChart(
                  LineChartData(
                    minX: 1,
                    maxX: maxX,
                    minY: 0,
                    maxY: maxY,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: interval,
                      getDrawingHorizontalLine: (value) {
                        return FlLine(
                          color:
                              theme.colorScheme.outline.withValues(alpha: 0.15),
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
                        sideTitles: SideTitles(
                          showTitles: false,
                        ),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: false,
                        ),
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
                          reservedSize: 28,
                          interval: 1,
                          getTitlesWidget: (value, meta) {
                            final day = value.toInt();

                            final showLabel = day == 1 ||
                                day == lastDay ||
                                (day % 5 == 0 && lastDay - day >= 3);

                            if (!showLabel || day > lastDay) {
                              return const SizedBox.shrink();
                            }

                            return SideTitleWidget(
                              meta: meta,
                              space: 8,
                              child: Text(
                                numberFormat.format(day),
                                style: axisStyle,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        spots: spots,
                        isCurved: false,
                        color: chartColor,
                        barWidth: 3,
                        isStrokeCapRound: true,
                        dotData: FlDotData(
                          show: true,
                          checkToShowDot: (spot, barData) {
                            return spot.y > 0;
                          },
                          getDotPainter: (spot, percent, barData, index) {
                            final unusual =
                                unusualDays.contains(spot.x.toInt());

                            return FlDotCirclePainter(
                              radius: unusual ? 5 : 3,
                              color: unusual
                                  ? ReportChartColors.expense
                                  : chartColor,
                              strokeWidth: 1.5,
                              strokeColor: theme.colorScheme.surface,
                            );
                          },
                        ),
                        belowBarData: BarAreaData(
                          show: true,
                          color: chartColor.withValues(
                            alpha: 0.12,
                          ),
                        ),
                      ),
                      if (showExpected)
                        LineChartBarData(
                          spots: expectedSpots,
                          isCurved: false,
                          color: expectedColor,
                          barWidth: 2,
                          dashArray: [6, 4],
                          dotData: const FlDotData(show: false),
                        ),
                    ],
                    lineTouchData: LineTouchData(
                      enabled: true,
                      handleBuiltInTouches: true,
                      touchTooltipData: LineTouchTooltipData(
                        fitInsideHorizontally: true,
                        fitInsideVertically: true,
                        getTooltipColor: (spot) {
                          return theme.colorScheme.inverseSurface;
                        },
                        getTooltipItems: (touchedSpots) {
                          return touchedSpots.map((spot) {
                            final date = DateTime(
                              report.month.year,
                              report.month.month,
                              spot.x.toInt(),
                            );

                            final dateLabel =
                                DateFormat.MMMd(locale).format(date);

                            final prefix = spot.barIndex == 1
                                ? '${t.reportForecastExpectedDaily}: '
                                : '';

                            return LineTooltipItem(
                              '$dateLabel\n'
                              '$prefix${formatEgp(spot.y, locale: locale)}',
                              TextStyle(
                                color: theme.colorScheme.onInverseSurface,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            );
                          }).toList();
                        },
                      ),
                    ),
                  ),
                  duration: const Duration(
                    milliseconds: 250,
                  ),
                ),
              ),
              // The axis title sits right under the day numbers, before the
              // legends, so it reads as the label of the axis.
              Text(
                t.reportChartDay,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              // Legends wrap onto a second line on narrow screens or with
              // large text instead of overflowing.
              if (showExpected)
                Wrap(
                  key: const Key('daily-chart-expected-legend'),
                  alignment: WrapAlignment.center,
                  spacing: 16,
                  runSpacing: 4,
                  children: [
                    _LegendItem(
                      marker: Container(width: 16, height: 3, color: chartColor),
                      label: t.reportDailySpending,
                      style: axisStyle,
                    ),
                    _LegendItem(
                      marker: Container(
                        width: 16,
                        height: 2,
                        color: expectedColor,
                      ),
                      label: t.reportForecastExpectedDaily,
                      style: axisStyle,
                    ),
                  ],
                ),
              if (unusualDays.isNotEmpty)
                Wrap(
                  key: const Key('daily-chart-anomaly-legend'),
                  alignment: WrapAlignment.center,
                  children: [
                    _LegendItem(
                      marker: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: ReportChartColors.expense,
                          shape: BoxShape.circle,
                        ),
                      ),
                      label: t.reportAnomalyLegend,
                      style: axisStyle,
                    ),
                  ],
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One legend entry: a colour marker and its label.
///
/// The label wraps inside the available width, so a long translation or a
/// large text size never overflows the chart card.
class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.marker,
    required this.label,
    required this.style,
  });

  final Widget marker;
  final String label;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        marker,
        const SizedBox(width: 6),
        Flexible(child: Text(label, style: style)),
      ],
    );
  }
}
