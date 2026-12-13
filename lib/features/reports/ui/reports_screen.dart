import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/load_error_view.dart';
import '../../../l10n/app_localizations.dart';
import '../../transactions/logic/transaction_providers.dart';
import '../logic/report_providers.dart';
import 'charts/report_charts.dart';
import 'widgets/category_spending_list.dart';
import 'widgets/financial_summary.dart';
import 'widgets/report_month_selector.dart';
import 'widgets/report_statistics.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);

    final selectedMonth = ref.watch(
      selectedReportMonthProvider,
    );

    final reportAsync = ref.watch(
      monthlyReportProvider,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(t.reports),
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
                  ref.invalidate(
                    monthTransactionsProvider(selectedMonth),
                  );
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
                    const SizedBox(height: 24),
                    ReportCharts(report: report),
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
