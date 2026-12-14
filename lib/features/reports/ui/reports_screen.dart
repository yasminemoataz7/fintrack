import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/load_error_view.dart';
import '../../../l10n/app_localizations.dart';
import '../data/anomaly_models.dart';
import '../logic/anomaly_providers.dart';
import '../logic/forecast_providers.dart';
import '../logic/report_providers.dart';
import 'charts/report_charts.dart';
import 'widgets/category_spending_list.dart';
import 'widgets/export_report_button.dart';
import 'widgets/financial_summary.dart';
import 'widgets/report_month_selector.dart';
import 'widgets/report_statistics.dart';
import 'widgets/spending_forecast_card.dart';
import 'widgets/unusual_spending_card.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);

    final reportAsync = ref.watch(
      monthlyReportProvider,
    );

    // The forecast is about the current month, so it is shown only there.
    final now = ref.watch(forecastClockProvider)();
    final selectedMonth = ref.watch(selectedReportMonthProvider);
    final isCurrentMonth =
        selectedMonth.year == now.year && selectedMonth.month == now.month;

    final expectedDailyRate = isCurrentMonth
        ? ref.watch(currentMonthForecastProvider).valueOrNull?.dailyRate
        : null;

    final unusualDays = {
      for (final anomaly
          in ref.watch(monthlyAnomaliesProvider).valueOrNull?.anomalies ??
              const <SpendingAnomaly>[])
        anomaly.date.day,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(t.reports),
        actions: const [ExportReportButton()],
      ),
      body: Column(
        children: [
          const ReportMonthSelector(),
          Expanded(
            child: reportAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(),
              ),
              error: (error, stackTrace) => LoadErrorView(
                message: t.reportLoadError,
                onRetry: () {
                  ref.invalidate(reportTransactionsProvider);
                },
              ),
              data: (report) {
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (report.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 32,
                        ),
                        child: Center(
                          child: Text(
                            t.reportNoTransactions,
                          ),
                        ),
                      )
                    else
                      FinancialSummary(report: report),
                    if (isCurrentMonth) ...[
                      const SizedBox(height: 24),
                      const SpendingForecastCard(),
                    ],
                    if (report.expenseCount > 0) ...[
                      const SizedBox(height: 24),
                      const UnusualSpendingCard(),
                    ],
                    const SizedBox(height: 24),
                    ReportCharts(
                      report: report,
                      expectedDailyRate: expectedDailyRate,
                      unusualDays: unusualDays,
                    ),
                    if (!report.isEmpty) ...[
                      const SizedBox(height: 24),
                      CategorySpendingList(report: report),
                      const SizedBox(height: 24),
                      ReportStatistics(report: report),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
