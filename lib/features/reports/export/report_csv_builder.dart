import 'dart:convert';

import '../../categories/data/category_models.dart';
import 'report_export_data.dart';
import 'report_pdf_builder.dart';

/// Builds a CSV of one month's report, for spreadsheets.
///
/// Labels and names are in the app language. Numbers stay machine-readable
/// in every language: amounts in EGP with two decimals and a dot
/// ("1500.00"), percentages as plain numbers ("27.3"), dates as YYYY-MM-DD.
/// Expenses are negative in the transaction list, so the column sums to the
/// net.
///
/// Sections, separated by an empty line:
/// 1. app name, title, month; creation date
/// 2. summary: label, value
/// 3. spending breakdown: category, amount, share %, count
/// 4. transactions: date, type, category, wallet, amount
///
/// Rows end with CRLF (RFC 4180). [buildReportCsvBytes] adds a UTF-8 byte
/// order mark so Excel shows Arabic correctly.
String buildReportCsv({
  required ReportExportData data,
  required ReportPdfLabels labels,
}) {
  final report = data.report;
  final savings = report.savingsRate;
  final top = report.topCategory;
  final amountHeader = '${labels.amount} (EGP)';

  final rows = <List<Object>>[
    [labels.appName, labels.title, labels.monthName],
    [labels.generatedOn],
    [],
    [labels.summary, amountHeader],
    [labels.totalIncome, _Number(csvMoney(report.totalIncomeInPiasters))],
    [labels.totalExpenses, _Number(csvMoney(report.totalExpensesInPiasters))],
    [labels.netIncome, _Number(csvMoney(report.netIncomeInPiasters))],
    [
      '${labels.savingsRate} (%)',
      savings == null ? '' : _Number(savings.toStringAsFixed(1)),
    ],
    [labels.transactionCount, _Number('${report.transactionCount}')],
    [
      labels.averageExpense,
      _Number(
        csvMoney(
          report.expenseCount == 0
              ? 0
              : (report.totalExpensesInPiasters / report.expenseCount).round(),
        ),
      ),
    ],
    [
      labels.topCategory,
      top == null ? '' : labels.categoryName(top.categoryId),
    ],
    [],
    [labels.spendingBreakdown],
    if (report.categorySpending.isEmpty)
      [labels.noExpenses]
    else ...[
      [labels.category, amountHeader, '${labels.share} (%)', labels.count],
      for (final c in report.categorySpending)
        [
          labels.categoryName(c.categoryId),
          _Number(csvMoney(c.amountInPiasters)),
          _Number(
            c.percentageOf(report.totalExpensesInPiasters).toStringAsFixed(1),
          ),
          _Number('${c.transactionCount}'),
        ],
    ],
    [],
    [labels.transactions],
    [labels.date, labels.type, labels.category, labels.wallet, amountHeader],
    for (final t in data.transactions)
      [
        _Number(csvDate(t.date)),
        t.type == EntryType.income ? labels.income : labels.expense,
        labels.categoryName(t.categoryId),
        labels.walletName(t.walletId),
        _Number(
          csvMoney(
            t.type == EntryType.income
                ? t.amountInPiasters
                : -t.amountInPiasters,
          ),
        ),
      ],
  ];

  final out = StringBuffer();
  for (final row in rows) {
    out
      ..write(row
          .map((cell) => cell is _Number
              ? csvField(cell.value, text: false)
              : csvField(cell as String))
          .join(','))
      ..write('\r\n');
  }
  return out.toString();
}

/// The CSV as UTF-8 bytes with a byte order mark.
List<int> buildReportCsvBytes({
  required ReportExportData data,
  required ReportPdfLabels labels,
}) =>
    [
      0xEF,
      0xBB,
      0xBF,
      ...utf8.encode(buildReportCsv(data: data, labels: labels))
    ];

/// Piasters as EGP with two decimals and a dot: 150050 -> "1500.50".
String csvMoney(int piasters) {
  final sign = piasters < 0 ? '-' : '';
  final abs = piasters.abs();
  return '$sign${abs ~/ 100}.${(abs % 100).toString().padLeft(2, '0')}';
}

/// YYYY-MM-DD.
String csvDate(DateTime date) => '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// One CSV cell, quoted when needed. A [text] cell that a spreadsheet would
/// run as a formula (it starts with = + - @, a tab or a carriage return)
/// gets a leading apostrophe, so a category named "=HYPERLINK(...)" stays
/// plain text.
String csvField(String value, {bool text = true}) {
  var cell = value;
  if (text && cell.isNotEmpty && _formulaStart.hasMatch(cell)) {
    cell = "'$cell";
  }
  final needsQuotes = cell.contains(',') ||
      cell.contains('"') ||
      cell.contains('\n') ||
      cell.contains('\r') ||
      cell != cell.trim();
  return needsQuotes ? '"${cell.replaceAll('"', '""')}"' : cell;
}

final _formulaStart = RegExp(r'^[=+\-@\t\r]');

/// A cell we wrote ourselves (amount, percentage, count or date), so it is
/// never treated as a formula even when it starts with "-".
class _Number {
  const _Number(this.value);

  final String value;
}
