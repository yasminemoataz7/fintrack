import 'dart:convert';
import 'dart:io';

import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/reports/export/report_export_data.dart';
import 'package:fintrack/features/reports/export/report_pdf_builder.dart';
import 'package:fintrack/features/reports/export/report_exporter.dart';
import 'package:fintrack/features/reports/logic/analytics_service.dart';
import 'package:fintrack/features/reports/ui/widgets/export_report_button.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:fintrack/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pdf/widgets.dart' as pw;

final november = DateTime(2026, 11);
final generatedAt = DateTime(2026, 12, 15, 9, 30);

/// "Food & Drinks" in Arabic, as a user might name a custom category.
const arabicFood = 'أكل وشرب';

AppTransaction tx(
  String id,
  EntryType type,
  double amount,
  DateTime date, {
  String? categoryId = 'c-food',
  String walletId = 'w-cash',
  String? note,
}) =>
    AppTransaction(
      id: id,
      walletId: walletId,
      type: type,
      amount: amount,
      occurredAt: date,
      categoryId: categoryId,
      note: note,
    );

final sample = [
  tx('inc', EntryType.income, 4500, DateTime(2026, 11, 1, 9),
      categoryId: 'c-allowance', walletId: 'w-bank'),
  tx('food-2', EntryType.expense, 85.5, DateTime(2026, 11, 20, 13),
      note: 'dinner with Sara'),
  tx('food-1', EntryType.expense, 120.25, DateTime(2026, 11, 3, 12)),
  tx('rent', EntryType.expense, 1500, DateTime(2026, 11, 2, 10),
      categoryId: 'c-rent', walletId: 'w-bank'),
  tx('oct', EntryType.expense, 999, DateTime(2026, 10, 31, 23, 59)),
  tx('dec', EntryType.expense, 999, DateTime(2026, 12, 1)),
];

ReportExportData exportData(List<AppTransaction> transactions) {
  final report = const AnalyticsService()
      .buildMonthlyReport(month: november, transactions: transactions);
  return ReportExportData.from(
    report: report,
    transactions: transactions,
    generatedAt: generatedAt,
  );
}

Future<ReportPdfLabels> labelsFor(String code, ReportExportData data) async {
  final t = await AppLocalizations.delegate.load(Locale(code));
  return reportPdfLabels(
    t: t,
    locale: code,
    isRtl: code == 'ar',
    data: data,
    categories: const {
      'c-food': Category(
        id: 'c-food',
        name: arabicFood,
        type: EntryType.expense,
        icon: 'restaurant',
      ),
    },
    walletNames: const {'w-cash': 'Cash', 'w-bank': 'CIB Card'},
  );
}

ReportPdfFonts loadFonts() {
  pw.Font font(String name) => pw.Font.ttf(
        File('assets/fonts/$name').readAsBytesSync().buffer.asByteData(),
      );
  return ReportPdfFonts(
    arabic: font('NotoNaskhArabic-Regular.ttf'),
    arabicBold: font('NotoNaskhArabic-Bold.ttf'),
  );
}

bool isPdf(List<int> bytes) =>
    bytes.length > 1000 && ascii.decode(bytes.sublist(0, 5)) == '%PDF-';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting();
  });

  group('ReportExportData', () {
    test('keeps only the month, oldest first, in exact piasters', () {
      final data = exportData(sample);

      expect(data.month, november);
      expect(data.fileName, 'fintrack-report-2026-11.pdf');
      expect(data.csvFileName, 'fintrack-report-2026-11.csv');
      expect(data.transactions.map((t) => t.date.day), [1, 2, 3, 20]);
      expect(
        data.transactions.map((t) => t.amountInPiasters),
        [450000, 150000, 12025, 8550],
      );
      expect(data.transactions.first.type, EntryType.income);
      expect(data.transactions.first.walletId, 'w-bank');
      expect(data.report.totalExpensesInPiasters, 170575);
    });

    test('pads single-digit months in the file name', () {
      final report = const AnalyticsService()
          .buildMonthlyReport(month: DateTime(2027, 3), transactions: []);
      final data = ReportExportData.from(
        report: report,
        transactions: const [],
        generatedAt: generatedAt,
      );

      expect(data.fileName, 'fintrack-report-2027-03.pdf');
      expect(data.transactions, isEmpty);
    });
  });

  group('reportPdfLabels', () {
    test('formats English values', () async {
      final data = exportData(sample);
      final labels = await labelsFor('en', data);

      expect(labels.isRtl, isFalse);
      expect(labels.title, 'Monthly report');
      expect(labels.monthName, 'November 2026');
      expect(labels.generatedOn, 'Created on Dec 15, 2026 09:30');
      expect(labels.money(1500), 'EGP 1,500.00');
      expect(labels.percent(27.26), '27.3%');
      expect(labels.day(DateTime(2026, 11, 3)), 'Nov 3');
      expect(labels.categoryName('c-food'), arabicFood);
      expect(labels.categoryName(null), 'Uncategorized');
      expect(labels.categoryName('c-gone'), 'Unknown category');
      expect(labels.walletName('w-bank'), 'CIB Card');
      expect(labels.walletName('w-gone'), 'Unknown wallet');
      expect(labels.page(1, 3), 'Page 1 of 3');
    });

    test('uses the Arabic translation in Arabic', () async {
      final labels = await labelsFor('ar', exportData(sample));

      expect(labels.isRtl, isTrue);
      expect(labels.title, 'التقرير الشهري');
      expect(labels.transactions, 'المعاملات');
      expect(labels.page(1, 3), 'صفحة 1 من 3');
    });
  });

  group('buildReportPdf', () {
    test('builds an English PDF', () async {
      final data = exportData(sample);
      final bytes = await buildReportPdf(
        data: data,
        labels: await labelsFor('en', data),
        fonts: loadFonts(),
      );

      expect(isPdf(bytes), isTrue);
    });

    test('builds an Arabic PDF with the bundled font', () async {
      final data = exportData(sample);
      final bytes = await buildReportPdf(
        data: data,
        labels: await labelsFor('ar', data),
        fonts: loadFonts(),
      );

      expect(isPdf(bytes), isTrue);
    });

    test('handles a month with no expenses', () async {
      final data = exportData([sample.first]);
      final bytes = await buildReportPdf(
        data: data,
        labels: await labelsFor('en', data),
      );

      expect(isPdf(bytes), isTrue);
    });

    test('spreads many transactions over several pages', () async {
      final many = [
        for (var i = 0; i < 300; i++)
          tx('m$i', EntryType.expense, 10, DateTime(2026, 11, 1 + i % 30, 12)),
      ];
      final small = exportData(sample);
      final large = exportData(many);

      final smallBytes = await buildReportPdf(
        data: small,
        labels: await labelsFor('en', small),
      );
      final largeBytes = await buildReportPdf(
        data: large,
        labels: await labelsFor('en', large),
      );

      expect(isPdf(largeBytes), isTrue);
      expect(largeBytes.length, greaterThan(smallBytes.length * 2));
    });
  });

  group('txt', () {
    final fonts = loadFonts();
    final ltr = PdfTextContext(
      direction: pw.TextDirection.ltr,
      latin: pw.Font.helvetica(),
      latinBold: pw.Font.helveticaBold(),
      arabic: fonts.arabic,
      arabicBold: fonts.arabicBold,
    );
    final rtl = PdfTextContext(
      direction: pw.TextDirection.rtl,
      latin: pw.Font.helvetica(),
      latinBold: pw.Font.helveticaBold(),
      arabic: fonts.arabic,
    );

    String plain(pw.Text text) => (text.text as pw.TextSpan).text!;

    test('lays out Arabic right-to-left in the Arabic font', () {
      final text = txt(arabicFood, ltr);

      expect(text.textDirection, pw.TextDirection.rtl);
      expect(text.text.style?.font, fonts.arabic);
    });

    test('keeps Latin text left-to-right in an Arabic report', () {
      expect(txt('Groceries', rtl).textDirection, pw.TextDirection.ltr);
    });

    test('numbers follow the report direction', () {
      expect(txt('59', rtl).textDirection, pw.TextDirection.rtl);
      expect(txt('59', ltr).textDirection, pw.TextDirection.ltr);
    });

    test('removes invisible direction marks', () {
      expect(
        plain(txt('‎-750.00 EGP‏', rtl)),
        '-750.00 EGP',
      );
    });
  });

  group('ReportExporter', () {
    test('saves the PDF with a safe name and opens the share sheet', () async {
      final folder = await Directory.systemTemp.createTemp('fintrack-pdf');
      addTearDown(() => folder.delete(recursive: true));

      File? shared;
      String? mimeType;
      String? subject;
      final exporter = ReportExporter(
        directory: () async => folder,
        share: (file, mime, s) async {
          shared = file;
          mimeType = mime;
          subject = s;
        },
      );

      final data = exportData(sample);
      final file = await exporter.export(
        data,
        await labelsFor('ar', data),
        subject: 'FinTrack report',
      );

      expect(file.path.endsWith('fintrack-report-2026-11.pdf'), isTrue);
      expect(await file.exists(), isTrue);
      expect(isPdf(await file.readAsBytes()), isTrue);
      expect(shared?.path, file.path);
      expect(mimeType, 'application/pdf');
      expect(subject, 'FinTrack report');
    });

    test('saves a CSV with a byte order mark and shares it as text/csv',
        () async {
      final folder = await Directory.systemTemp.createTemp('fintrack-csv');
      addTearDown(() => folder.delete(recursive: true));

      String? mimeType;
      final exporter = ReportExporter(
        directory: () async => folder,
        share: (file, mime, s) async => mimeType = mime,
      );

      final data = exportData(sample);
      final file = await exporter.export(
        data,
        await labelsFor('ar', data),
        subject: 'x',
        format: ReportExportFormat.csv,
      );

      expect(file.path.endsWith('fintrack-report-2026-11.csv'), isTrue);
      final bytes = await file.readAsBytes();
      expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
      expect(utf8.decode(bytes.skip(3).toList()), contains(arabicFood));
      expect(mimeType, 'text/csv');
    });

    test('does not share when saving fails', () async {
      var shared = false;
      final exporter = ReportExporter(
        directory: () async => throw const FileSystemException('no space'),
        share: (file, mime, s) async => shared = true,
      );
      final data = exportData(sample);

      await expectLater(
        exporter.export(data, await labelsFor('en', data), subject: 'x'),
        throwsA(isA<FileSystemException>()),
      );
      expect(shared, isFalse);
    });
  });
}
