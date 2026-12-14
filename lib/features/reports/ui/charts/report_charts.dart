import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../data/report_models.dart';
import 'category_donut_chart.dart';
import 'daily_spending_chart.dart';
import 'monthly_comparison_chart.dart';

class ReportCharts extends StatelessWidget {
  const ReportCharts({
    super.key,
    required this.report,
    this.expectedDailyRate,
  });

  final MonthlyReport report;

  /// Passed to the daily chart to draw the forecast's expected daily line.
  final double? expectedDailyRate;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.reportCharts,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        if (!report.isEmpty) ...[
          CategoryDonutChart(report: report),
          const SizedBox(height: 16),
          DailySpendingChart(
            report: report,
            expectedDailyRate: expectedDailyRate,
          ),
          const SizedBox(height: 16),
        ],
        const MonthlyComparisonChart(),
      ],
    );
  }
}
