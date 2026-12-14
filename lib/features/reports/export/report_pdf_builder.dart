import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../categories/data/category_models.dart';
import 'report_export_data.dart';

/// Every piece of text and formatting the PDF needs, already in the user's
/// app language. Built from AppLocalizations by the UI; plain values here
/// keep the PDF builder free of Flutter.
class ReportPdfLabels {
  const ReportPdfLabels({
    required this.isRtl,
    required this.appName,
    required this.title,
    required this.monthName,
    required this.generatedOn,
    required this.summary,
    required this.totalIncome,
    required this.totalExpenses,
    required this.netIncome,
    required this.savingsRate,
    required this.transactionCount,
    required this.averageExpense,
    required this.topCategory,
    required this.notAvailable,
    required this.spendingBreakdown,
    required this.noExpenses,
    required this.category,
    required this.amount,
    required this.share,
    required this.count,
    required this.transactions,
    required this.date,
    required this.type,
    required this.wallet,
    required this.income,
    required this.expense,
    required this.money,
    required this.percent,
    required this.number,
    required this.day,
    required this.categoryName,
    required this.walletName,
    required this.page,
  });

  final bool isRtl;
  final String appName;
  final String title;
  final String monthName;
  final String generatedOn;
  final String summary;
  final String totalIncome;
  final String totalExpenses;
  final String netIncome;
  final String savingsRate;
  final String transactionCount;
  final String averageExpense;
  final String topCategory;
  final String notAvailable;
  final String spendingBreakdown;
  final String noExpenses;
  final String category;
  final String amount;
  final String share;
  final String count;
  final String transactions;
  final String date;
  final String type;
  final String wallet;
  final String income;
  final String expense;

  /// EGP amount, e.g. "EGP 1,250.50" or its Arabic form.
  final String Function(double egp) money;

  /// A percentage given as 0–100, e.g. "40%".
  final String Function(double percent) percent;
  final String Function(int value) number;

  /// A transaction date, e.g. "Dec 14".
  final String Function(DateTime date) day;
  final String Function(String? categoryId) categoryName;
  final String Function(String walletId) walletName;

  /// "Page 1 of 3".
  final String Function(int current, int total) page;
}

/// Fonts for the PDF. [arabic] and [arabicBold] are used as fallbacks so
/// Arabic text (Arabic UI, or Arabic category names in an English report)
/// is drawn and shaped correctly.
class ReportPdfFonts {
  const ReportPdfFonts({this.arabic, this.arabicBold});

  final pw.Font? arabic;
  final pw.Font? arabicBold;
}

/// Builds an A4 PDF of one month's report.
Future<Uint8List> buildReportPdf({
  required ReportExportData data,
  required ReportPdfLabels labels,
  ReportPdfFonts fonts = const ReportPdfFonts(),
}) {
  final report = data.report;
  final direction = labels.isRtl ? pw.TextDirection.rtl : pw.TextDirection.ltr;

  // Arabic report: Arabic font first, Helvetica for Latin text such as
  // "Groceries" or "%". English report: the other way round, so Arabic
  // category names still render.
  final latin = pw.Font.helvetica();
  final latinBold = pw.Font.helveticaBold();
  final rtlFonts = labels.isRtl && fonts.arabic != null;
  final theme = pw.ThemeData.withFont(
    base: rtlFonts ? fonts.arabic : latin,
    bold: rtlFonts ? (fonts.arabicBold ?? fonts.arabic) : latinBold,
    fontFallback: rtlFonts
        ? [latin, latinBold]
        : [
            if (fonts.arabic != null) fonts.arabic!,
            if (fonts.arabicBold != null) fonts.arabicBold!,
          ],
  );

  final textContext = PdfTextContext(
    direction: direction,
    arabic: fonts.arabic,
    arabicBold: fonts.arabicBold,
    latin: latin,
    latinBold: latinBold,
  );

  const accent = PdfColor.fromInt(0xFF22C38E);
  const muted = PdfColor.fromInt(0xFF6B7280);
  const lightRow = PdfColor.fromInt(0xFFF3F4F6);

  final document = pw.Document(
    title: '${labels.appName} ${labels.title} ${labels.monthName}',
    author: labels.appName,
    creator: labels.appName,
  );

  pw.Widget heading(String text) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 18, bottom: 8),
        child: txt(
          text,
          textContext,
          style: pw.TextStyle(
            fontSize: 14,
            fontWeight: pw.FontWeight.bold,
            color: accent,
          ),
        ),
      );

  /// A table whose columns are mirrored for right-to-left languages.
  /// [numeric] columns are aligned to the end of the reading direction.
  pw.Widget table({
    required List<String> headers,
    required List<List<String>> rows,
    Set<int> numeric = const {},
    Map<int, pw.TableColumnWidth> widths = const {},
  }) {
    List<T> ordered<T>(List<T> cells) =>
        labels.isRtl ? cells.reversed.toList() : cells;

    final columns = headers.length;
    int visual(int column) => labels.isRtl ? columns - 1 - column : column;

    pw.Alignment alignFor(int column) {
      final end = numeric.contains(column);
      final right = labels.isRtl ? !end : end;
      return right ? pw.Alignment.centerRight : pw.Alignment.centerLeft;
    }

    pw.Widget cell(String text, int column, {bool header = false}) =>
        pw.Container(
          alignment: alignFor(column),
          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: txt(
            text,
            textContext,
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: header ? PdfColors.white : null,
            ),
          ),
        );

    return pw.Table(
      columnWidths: {
        for (final entry in widths.entries) visual(entry.key): entry.value,
      },
      border: const pw.TableBorder(
        horizontalInside: pw.BorderSide(color: lightRow, width: 0.5),
      ),
      children: [
        pw.TableRow(
          repeat: true,
          decoration: const pw.BoxDecoration(color: accent),
          children: ordered([
            for (var i = 0; i < columns; i++) cell(headers[i], i, header: true),
          ]),
        ),
        for (var r = 0; r < rows.length; r++)
          pw.TableRow(
            decoration:
                r.isOdd ? const pw.BoxDecoration(color: lightRow) : null,
            children: ordered([
              for (var i = 0; i < columns; i++) cell(rows[r][i], i),
            ]),
          ),
      ],
    );
  }

  final savings = report.savingsRate;
  final top = report.topCategory;

  final summaryRows = [
    [labels.totalIncome, labels.money(report.totalIncome)],
    [labels.totalExpenses, labels.money(report.totalExpenses)],
    [labels.netIncome, labels.money(report.netIncome)],
    [
      labels.savingsRate,
      savings == null ? labels.notAvailable : labels.percent(savings),
    ],
    [labels.transactionCount, labels.number(report.transactionCount)],
    [labels.averageExpense, labels.money(report.averageExpense)],
    [
      labels.topCategory,
      top == null ? labels.notAvailable : labels.categoryName(top.categoryId),
    ],
  ];

  final categoryRows = [
    for (final c in report.categorySpending)
      [
        labels.categoryName(c.categoryId),
        labels.money(c.amount),
        labels.percent(c.percentageOf(report.totalExpensesInPiasters)),
        labels.number(c.transactionCount),
      ],
  ];

  final transactionRows = [
    for (final t in data.transactions)
      [
        labels.day(t.date),
        t.type == EntryType.income ? labels.income : labels.expense,
        labels.categoryName(t.categoryId),
        labels.walletName(t.walletId),
        t.type == EntryType.income
            ? labels.money(t.amount)
            : labels.money(-t.amount),
      ],
  ];

  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      theme: theme,
      textDirection: direction,
      header: (context) => pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 12),
        decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: accent, width: 2)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                txt(
                  labels.appName,
                  textContext,
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                    color: accent,
                  ),
                ),
                txt(
                  '${labels.title} · ${labels.monthName}',
                  textContext,
                  style: const pw.TextStyle(fontSize: 12),
                ),
              ],
            ),
            txt(
              labels.generatedOn,
              textContext,
              style: const pw.TextStyle(fontSize: 9, color: muted),
            ),
          ],
        ),
      ),
      footer: (context) => pw.Container(
        alignment: pw.Alignment.center,
        padding: const pw.EdgeInsets.only(top: 8),
        child: txt(
          labels.page(context.pageNumber, context.pagesCount),
          textContext,
          style: const pw.TextStyle(fontSize: 9, color: muted),
        ),
      ),
      build: (context) => [
        heading(labels.summary),
        table(
          headers: [labels.summary, labels.amount],
          rows: summaryRows,
          numeric: {1},
          widths: const {0: pw.FlexColumnWidth(2), 1: pw.FlexColumnWidth(1)},
        ),
        heading(labels.spendingBreakdown),
        if (categoryRows.isEmpty)
          txt(labels.noExpenses, textContext)
        else
          table(
            headers: [
              labels.category,
              labels.amount,
              labels.share,
              labels.count
            ],
            rows: categoryRows,
            numeric: {1, 2, 3},
            widths: const {
              0: pw.FlexColumnWidth(3),
              1: pw.FlexColumnWidth(2),
              2: pw.FlexColumnWidth(1),
              3: pw.FlexColumnWidth(1),
            },
          ),
        heading(labels.transactions),
        table(
          headers: [
            labels.date,
            labels.type,
            labels.category,
            labels.wallet,
            labels.amount,
          ],
          rows: transactionRows,
          numeric: {4},
          widths: const {
            0: pw.FlexColumnWidth(1.2),
            1: pw.FlexColumnWidth(1.2),
            2: pw.FlexColumnWidth(2.2),
            3: pw.FlexColumnWidth(1.8),
            4: pw.FlexColumnWidth(1.8),
          },
        ),
      ],
    ),
  );

  return document.save();
}

/// Invisible direction marks that number formatting adds for Arabic. The
/// PDF engine lays out text direction itself and has no glyphs for them.
final _bidiMarks = RegExp('[\u200E\u200F\u061C\u202A-\u202E\u2066-\u2069]');

final _arabicLetters = RegExp('[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDFF]');

final _latinLetters = RegExp('[A-Za-z]');

/// The report's reading direction and fonts, for [txt].
class PdfTextContext {
  const PdfTextContext({
    required this.direction,
    required this.latin,
    required this.latinBold,
    this.arabic,
    this.arabicBold,
  });

  final pw.TextDirection direction;
  final pw.Font latin;
  final pw.Font latinBold;
  final pw.Font? arabic;
  final pw.Font? arabicBold;
}

/// Text laid out by what it contains:
/// - with Arabic letters: right-to-left in the Arabic font, so an Arabic
///   category name in an English report is joined and ordered correctly;
/// - with Latin letters: left-to-right, so "Groceries" isn't reversed in an
///   Arabic report;
/// - numbers alone: the report's direction.
pw.Text txt(String text, PdfTextContext context, {pw.TextStyle? style}) {
  final cleaned = text.replaceAll(_bidiMarks, '');

  if (_arabicLetters.hasMatch(cleaned) && context.arabic != null) {
    return pw.Text(
      cleaned,
      textDirection: pw.TextDirection.rtl,
      style: (style ?? const pw.TextStyle()).copyWith(
        font: context.arabic,
        fontNormal: context.arabic,
        fontBold: context.arabicBold ?? context.arabic,
        fontFallback: [context.latin, context.latinBold],
      ),
    );
  }

  return pw.Text(
    cleaned,
    style: style,
    textDirection: _latinLetters.hasMatch(cleaned)
        ? pw.TextDirection.ltr
        : context.direction,
  );
}
