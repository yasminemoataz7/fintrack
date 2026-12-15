import '../../categories/data/category_models.dart';
import '../../transactions/data/transaction_models.dart';
import '../data/report_models.dart';

/// One transaction row in an exported report. Notes and receipts are left
/// out on purpose: they can be personal.
class ExportTransaction {
  const ExportTransaction({
    required this.date,
    required this.type,
    required this.categoryId,
    required this.walletId,
    required this.amountInPiasters,
  });

  final DateTime date;
  final EntryType type;
  final String? categoryId;
  final String walletId;
  final int amountInPiasters;

  double get amount => amountInPiasters / 100;
}

/// Everything an exported monthly report contains, taken from one snapshot
/// of the data so the totals and the transaction list always agree.
class ReportExportData {
  ReportExportData({
    required this.report,
    required this.generatedAt,
    required List<ExportTransaction> transactions,
  }) : transactions = List.unmodifiable(transactions);

  /// Builds the export for [report]'s month from [transactions]. Anything
  /// outside that month is ignored. Rows are oldest first.
  factory ReportExportData.from({
    required MonthlyReport report,
    required Iterable<AppTransaction> transactions,
    required DateTime generatedAt,
  }) {
    final start = DateTime(report.month.year, report.month.month);
    final end = DateTime(report.month.year, report.month.month + 1);

    final rows = <ExportTransaction>[
      for (final t in transactions)
        if (!t.occurredAt.toLocal().isBefore(start) &&
            t.occurredAt.toLocal().isBefore(end))
          ExportTransaction(
            date: t.occurredAt.toLocal(),
            type: t.type,
            categoryId: t.categoryId,
            walletId: t.walletId,
            amountInPiasters: (t.amount * 100).round(),
          ),
    ]..sort((a, b) => a.date.compareTo(b.date));

    return ReportExportData(
      report: report,
      generatedAt: generatedAt,
      transactions: rows,
    );
  }

  final MonthlyReport report;
  final DateTime generatedAt;
  final List<ExportTransaction> transactions;

  DateTime get month => report.month;

  /// Safe file name, e.g. fintrack-report-2026-12.pdf
  String get fileName => fileNameWith('pdf');

  /// Safe file name, e.g. fintrack-report-2026-12.csv
  String get csvFileName => fileNameWith('csv');

  /// fintrack-report-YYYY-MM.[extension]
  String fileNameWith(String extension) =>
      'fintrack-report-${month.year}-${month.month.toString().padLeft(2, '0')}.$extension';
}
