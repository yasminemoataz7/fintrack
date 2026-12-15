import 'dart:async';
import 'dart:io';

import 'package:fintrack/features/reports/export/report_export_data.dart';
import 'package:fintrack/features/reports/export/report_pdf_builder.dart';
import 'package:fintrack/features/reports/export/report_exporter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'report_test_app.dart';

/// Records what would be exported instead of building and sharing a file.
class FakeReportExporter extends ReportExporter {
  FakeReportExporter({this.error, this.gate});

  final Object? error;
  final Completer<void>? gate;
  final calls = <(ReportExportData, ReportPdfLabels, String)>[];
  final formats = <ReportExportFormat>[];

  @override
  Future<File> export(
    ReportExportData data,
    ReportPdfLabels labels, {
    required String subject,
    ReportExportFormat format = ReportExportFormat.pdf,
  }) async {
    calls.add((data, labels, subject));
    formats.add(format);
    if (gate != null) await gate!.future;
    if (error != null) throw error!;
    return File(data.fileNameWith(format.name));
  }
}

final exportMenu = find.byKey(const Key('reports-export'));

/// Opens the export menu and picks [item] ('pdf' or 'csv').
Future<void> pick(WidgetTester tester, String item) async {
  await tester.tap(exportMenu);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key('reports-export-$item')));
}

void main() {
  testWidgets('exports the selected month in English', (tester) async {
    final exporter = FakeReportExporter();
    await pumpReportsScreen(
      tester,
      overrides: [reportExporterProvider.overrideWithValue(exporter)],
    );

    await pick(tester, 'pdf');
    await tester.pumpAndSettle();

    expect(exporter.calls, hasLength(1));
    expect(exporter.formats.single, ReportExportFormat.pdf);
    final (data, labels, subject) = exporter.calls.single;
    expect(data.month, currentMonth);
    expect(data.transactions, hasLength(6));
    expect(labels.isRtl, isFalse);
    expect(labels.title, 'Monthly report');
    expect(labels.categoryName('c-groceries'), 'Groceries');
    expect(subject, contains('Monthly report'));
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('exports a CSV from the same menu', (tester) async {
    final exporter = FakeReportExporter();
    await pumpReportsScreen(
      tester,
      overrides: [reportExporterProvider.overrideWithValue(exporter)],
    );

    await tester.tap(exportMenu);
    await tester.pumpAndSettle();
    expect(find.text('Export PDF'), findsOneWidget);
    expect(find.text('Export CSV'), findsOneWidget);

    await tester.tap(find.byKey(const Key('reports-export-csv')));
    await tester.pumpAndSettle();

    expect(exporter.formats.single, ReportExportFormat.csv);
    final (data, _, _) = exporter.calls.single;
    expect(data.transactions, hasLength(6));
  });

  testWidgets('exports in Arabic, right-to-left, when the app is in Arabic',
      (tester) async {
    final exporter = FakeReportExporter();
    await pumpReportsScreen(
      tester,
      locale: const Locale('ar'),
      overrides: [reportExporterProvider.overrideWithValue(exporter)],
    );

    await pick(tester, 'csv');
    await tester.pumpAndSettle();

    final (_, labels, _) = exporter.calls.single;
    expect(labels.isRtl, isTrue);
    expect(labels.title, 'التقرير الشهري');
    expect(exporter.formats.single, ReportExportFormat.csv);
  });

  testWidgets('shows a message instead of exporting an empty month',
      (tester) async {
    final exporter = FakeReportExporter();
    await pumpReportsScreen(
      tester,
      month: emptyMonth,
      overrides: [reportExporterProvider.overrideWithValue(exporter)],
    );

    await pick(tester, 'pdf');
    await tester.pumpAndSettle();

    expect(exporter.calls, isEmpty);
    expect(find.text('There are no transactions to export this month.'),
        findsOneWidget);
  });

  testWidgets('shows a message when the export fails', (tester) async {
    final exporter = FakeReportExporter(error: Exception('disk full'));
    await pumpReportsScreen(
      tester,
      overrides: [reportExporterProvider.overrideWithValue(exporter)],
    );

    await pick(tester, 'csv');
    await tester.pumpAndSettle();

    expect(find.text("Couldn't create the file. Please try again."),
        findsOneWidget);
  });

  testWidgets('shows a spinner and ignores taps while exporting',
      (tester) async {
    final gate = Completer<void>();
    final exporter = FakeReportExporter(gate: gate);
    await pumpReportsScreen(
      tester,
      overrides: [reportExporterProvider.overrideWithValue(exporter)],
    );

    await pick(tester, 'pdf');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    final busy = find.byKey(const Key('reports-export-busy'));
    expect(
      find.descendant(
          of: busy, matching: find.byType(CircularProgressIndicator)),
      findsOneWidget,
    );
    expect(exportMenu, findsNothing);
    await tester.tap(busy);
    await tester.pump();
    expect(exporter.calls, hasLength(1));

    gate.complete();
    await tester.pumpAndSettle();
    expect(exportMenu, findsOneWidget);
  });
}
