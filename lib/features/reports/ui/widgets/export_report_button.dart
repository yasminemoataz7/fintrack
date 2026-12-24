import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../../core/utils/money.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../categories/data/category_models.dart';
import '../../../categories/ui/category_labels.dart';
import '../../../transactions/logic/transaction_providers.dart';
import '../../../wallets/logic/wallet_providers.dart';
import '../../export/report_export_data.dart';
import '../../export/report_pdf_builder.dart';
import '../../export/report_exporter.dart';
import '../../logic/forecast_providers.dart';
import '../../logic/report_providers.dart';

/// App bar menu that exports the selected month as a PDF or a CSV in the
/// app's current language and opens the share sheet.
class ExportReportButton extends ConsumerStatefulWidget {
  const ExportReportButton({super.key});

  @override
  ConsumerState<ExportReportButton> createState() => _ExportReportButtonState();
}

class _ExportReportButtonState extends ConsumerState<ExportReportButton> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    if (_busy) {
      return const Padding(
        key: Key('reports-export-busy'),
        padding: EdgeInsets.all(14),
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    return PopupMenuButton<ReportExportFormat>(
      key: const Key('reports-export'),
      tooltip: t.reportExportMenu,
      icon: const Icon(Icons.ios_share_outlined),
      onSelected: _export,
      itemBuilder: (context) => [
        PopupMenuItem(
          key: const Key('reports-export-pdf'),
          value: ReportExportFormat.pdf,
          child: ListTile(
            leading: const Icon(Icons.picture_as_pdf_outlined),
            title: Text(t.reportExportPdf),
          ),
        ),
        PopupMenuItem(
          key: const Key('reports-export-csv'),
          value: ReportExportFormat.csv,
          child: ListTile(
            leading: const Icon(Icons.table_chart_outlined),
            title: Text(t.reportExportCsv),
          ),
        ),
      ],
    );
  }

  Future<void> _export(ReportExportFormat format) async {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final messenger = ScaffoldMessenger.of(context);

    final report = ref.read(monthlyReportProvider).valueOrNull;
    final grouped = ref.read(reportTransactionsByMonthProvider).valueOrNull;
    if (report == null || grouped == null || report.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(t.reportExportEmpty)));
      return;
    }

    setState(() => _busy = true);
    try {
      final now = ref.read(forecastClockProvider)();
      final categories = ref.read(categoriesByIdProvider);
      final wallets = await _walletNames();

      final data = ReportExportData.from(
        report: report,
        transactions: grouped[report.month] ?? const [],
        generatedAt: now,
      );
      final labels = reportPdfLabels(
        t: t,
        locale: locale,
        isRtl: isRtl,
        data: data,
        categories: categories,
        walletNames: wallets,
      );

      await ref.read(reportExporterProvider).export(
            data,
            labels,
            format: format,
            subject: '${t.appTitle} · ${labels.title} · ${labels.monthName}',
          );
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(t.reportExportFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Wallet names by id; empty (shown as "Unknown wallet") if they can't load.
  Future<Map<String, String>> _walletNames() async {
    try {
      final wallets = await ref
          .read(walletsProvider.future)
          .timeout(const Duration(seconds: 3));
      return {for (final w in wallets) w.id: w.name};
    } catch (_) {
      return const {};
    }
  }
}

/// The PDF text and formatting for [locale], from the app's translations.
ReportPdfLabels reportPdfLabels({
  required AppLocalizations t,
  required String locale,
  required bool isRtl,
  required ReportExportData data,
  required Map<String, Category> categories,
  required Map<String, String> walletNames,
}) {
  final number = NumberFormat.decimalPattern(locale);
  final percent = NumberFormat.percentPattern(locale)
    ..maximumFractionDigits = 1;

  return ReportPdfLabels(
    isRtl: isRtl,
    appName: t.appTitle,
    title: t.reportPdfTitle,
    monthName: DateFormat.yMMMM(locale).format(data.month),
    generatedOn: t.reportPdfGenerated(
      DateFormat.yMMMd(locale).add_Hm().format(data.generatedAt),
    ),
    summary: t.reportPdfSummary,
    totalIncome: t.reportTotalIncome,
    totalExpenses: t.reportTotalExpenses,
    netIncome: t.reportNetIncome,
    savingsRate: t.reportSavingsRate,
    transactionCount: t.reportTransactionCount,
    averageExpense: t.reportAverageExpense,
    topCategory: t.reportTopCategory,
    notAvailable: t.reportNotAvailable,
    spendingBreakdown: t.reportSpendingBreakdown,
    noExpenses: t.reportNoExpenses,
    category: t.category,
    amount: t.reportPdfAmount,
    share: t.reportPdfShare,
    count: t.reportPdfCount,
    transactions: t.reportPdfTransactions,
    date: t.dateLabel,
    type: t.reportPdfType,
    wallet: t.wallet,
    income: t.income,
    expense: t.expense,
    money: (egp) => formatEgp(egp, locale: locale),
    percent: (value) => percent.format(value / 100),
    number: (value) => number.format(value),
    day: (date) => DateFormat.MMMd(locale).format(date),
    categoryName: (id) => id == null
        ? t.reportUncategorized
        : switch (categories[id]) {
            final category? => categoryLabel(t, category),
            null => t.reportUnknownCategory,
          },
    walletName: (id) => walletNames[id] ?? t.reportPdfUnknownWallet,
    page: (current, total) => t.reportPdfPage(current, total),
  );
}
