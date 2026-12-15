import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import 'report_export_data.dart';
import 'report_pdf_builder.dart';

/// Saves a report PDF to the phone's temporary folder and opens the share
/// sheet. Works offline; nothing leaves the phone unless the user picks an
/// app in the share sheet.
class ReportPdfExporter {
  ReportPdfExporter({
    AssetBundle? bundle,
    Future<Directory> Function()? directory,
    Future<void> Function(File file, String subject)? share,
  })  : _bundle = bundle ?? rootBundle,
        _directory = directory ?? getTemporaryDirectory,
        _share = share ?? _shareWithSystemSheet;

  static const regularFontAsset = 'assets/fonts/NotoNaskhArabic-Regular.ttf';
  static const boldFontAsset = 'assets/fonts/NotoNaskhArabic-Bold.ttf';

  final AssetBundle _bundle;
  final Future<Directory> Function() _directory;
  final Future<void> Function(File file, String subject) _share;

  ReportPdfFonts? _fonts;

  /// Loads the bundled Arabic font once.
  Future<ReportPdfFonts> fonts() async {
    return _fonts ??= ReportPdfFonts(
      arabic: pw.Font.ttf(await _bundle.load(regularFontAsset)),
      arabicBold: pw.Font.ttf(await _bundle.load(boldFontAsset)),
    );
  }

  /// Builds the PDF bytes for [data].
  Future<Uint8List> build(ReportExportData data, ReportPdfLabels labels) async {
    return buildReportPdf(data: data, labels: labels, fonts: await fonts());
  }

  /// Builds, saves and shares the PDF. Returns the saved file.
  Future<File> export(
    ReportExportData data,
    ReportPdfLabels labels, {
    required String subject,
  }) async {
    final bytes = await build(data, labels);
    final folder = await _directory();
    final file =
        File('${folder.path}${Platform.pathSeparator}${data.fileName}');
    await file.writeAsBytes(bytes, flush: true);
    await _share(file, subject);
    return file;
  }

  static Future<void> _shareWithSystemSheet(File file, String subject) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        subject: subject,
      ),
    );
  }
}

final reportPdfExporterProvider = Provider<ReportPdfExporter>(
  (ref) => ReportPdfExporter(),
);
