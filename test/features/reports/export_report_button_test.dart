import 'dart:async';
import 'dart:io';

import 'package:fintrack/features/reports/export/report_export_data.dart';
import 'package:fintrack/features/reports/export/report_pdf_builder.dart';
import 'package:fintrack/features/reports/export/report_pdf_exporter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'report_test_app.dart';

/// Records what would be exported instead of building and sharing a file.
class FakeReportPdfExporter extends ReportPdfExporter {
  FakeReportPdfExporter({this.error, this.gate});

  final Object? error;
  final Completer<void>? gate;
  final calls = <(ReportExportData, ReportPdfLabels, String)>[];

  @override
  Future<File> export(
    ReportExportData data,
    ReportPdfLabels labels, {
    required String subject,
  }) async {
    calls.add((data, labels, subject));
    if (gate != null) await gate!.future;
    if (error != null) throw error!;
    return File(data.fileName);
  }
}

final exportButton = find.byKey(const Key('reports-export-pdf'));

void main() {
  testWidgets('exports the selected month in English', (tester) async {
    final exporter = FakeReportPdfExporter();
    await pumpReportsScreen(
      tester,
      overrides: [reportPdfExporterProvider.overrideWithValue(exporter)],
    );

    await tester.tap(exportButton);
    await tester.pumpAndSettle();

    expect(exporter.calls, hasLength(1));
    final (data, labels, subject) = exporter.calls.single;
    expect(data.month, currentMonth);
    expect(data.transactions, hasLength(6));
    expect(labels.isRtl, isFalse);
    expect(labels.title, 'Monthly report');
    expect(labels.categoryName('c-groceries'), 'Groceries');
    expect(subject, contains('Monthly report'));
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('exports in Arabic, right-to-left, when the app is in Arabic',
      (tester) async {
    final exporter = FakeReportPdfExporter();
    await pumpReportsScreen(
      tester,
      locale: const Locale('ar'),
      overrides: [reportPdfExporterProvider.overrideWithValue(exporter)],
    );

    await tester.tap(exportButton);
    await tester.pumpAndSettle();

    final (_, labels, _) = exporter.calls.single;
    expect(labels.isRtl, isTrue);
    expect(labels.title, 'التقرير الشهري');
  });

  testWidgets('shows a message instead of exporting an empty month',
      (tester) async {
    final exporter = FakeReportPdfExporter();
    await pumpReportsScreen(
      tester,
      month: emptyMonth,
      overrides: [reportPdfExporterProvider.overrideWithValue(exporter)],
    );

    await tester.tap(exportButton);
    await tester.pump();

    expect(exporter.calls, isEmpty);
    expect(find.text('There are no transactions to export this month.'),
        findsOneWidget);
  });

  testWidgets('shows a message when the export fails', (tester) async {
    final exporter = FakeReportPdfExporter(error: Exception('disk full'));
    await pumpReportsScreen(
      tester,
      overrides: [reportPdfExporterProvider.overrideWithValue(exporter)],
    );

    await tester.tap(exportButton);
    await tester.pumpAndSettle();

    expect(find.text("Couldn't create the PDF. Please try again."),
        findsOneWidget);
  });

  testWidgets('shows a spinner and ignores taps while exporting',
      (tester) async {
    final gate = Completer<void>();
    final exporter = FakeReportPdfExporter(gate: gate);
    await pumpReportsScreen(
      tester,
      overrides: [reportPdfExporterProvider.overrideWithValue(exporter)],
    );

    await tester.tap(exportButton);
    await tester.pump();
    await tester.pump();

    expect(
      find.descendant(
        of: exportButton,
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
    await tester.tap(exportButton);
    await tester.pump();
    expect(exporter.calls, hasLength(1));

    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.picture_as_pdf_outlined), findsOneWidget);
  });
}
