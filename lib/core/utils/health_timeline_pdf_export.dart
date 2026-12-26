import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../data/models/care_entry.dart';
import '../../domain/use_cases/health_timeline.dart';

/// Shares the exact PDF bytes that were rendered in the user's preview.
Future<void> shareHealthTimelinePdf(Uint8List pdfBytes) async {
  await Printing.sharePdf(
    bytes: pdfBytes,
    filename: 'lullabay-wybrane-wpisy-dla-lekarza.pdf',
  );
}

/// Generates a readable PDF containing only selected B8 categories and fields.
/// There are no lab values, attachments, profile fields, or automated analysis.
@visibleForTesting
Future<Uint8List> buildHealthTimelinePdfBytes(
  List<CareEntry> selectedEntries,
) async {
  final selectedIds = selectedEntries.map((entry) => entry.id).toSet();
  final ordered = HealthTimelineSelection.forExport(
    selectedEntries,
    selectedIds,
  );
  if (ordered.isEmpty) {
    throw ArgumentError.value(
      selectedEntries,
      'selectedEntries',
      'Must include at least one B8 entry.',
    );
  }

  final regular = pw.Font.ttf(
    await rootBundle.load('assets/fonts/Inter-Regular.ttf'),
  );
  final bold = pw.Font.ttf(
    await rootBundle.load('assets/fonts/Inter-Bold.ttf'),
  );
  final document = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
  );

  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      maxPages: 100,
      footer: (context) => pw.Container(
        margin: const pw.EdgeInsets.only(top: 12),
        padding: const pw.EdgeInsets.only(top: 5),
        decoration: pw.BoxDecoration(
          border: pw.Border(
            top: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
          ),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Lullabay · wybrane wpisy użytkownika',
              style: pw.TextStyle(font: regular, fontSize: 8),
            ),
            pw.Text(
              'Strona ${context.pageNumber} z ${context.pagesCount}',
              style: pw.TextStyle(font: regular, fontSize: 8),
            ),
          ],
        ),
      ),
      build: (context) => [
        pw.Text(
          'Wybrane wpisy z osi czasu',
          style: pw.TextStyle(font: bold, fontSize: 21),
        ),
        pw.SizedBox(height: 6),
        pw.Text(
          'Zestawienie zawiera wyłącznie pozycje zaznaczone przez użytkownika. '
          'To własne notatki, bez interpretacji, diagnozy ani oceny pilności.',
          style: pw.TextStyle(font: regular, fontSize: 9),
        ),
        pw.SizedBox(height: 16),
        for (final entry in ordered) ...[
          pw.Container(
            width: double.infinity,
            margin: const pw.EdgeInsets.only(bottom: 10),
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey400, width: 0.6),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  '${entry.type.label} · ${_formatDateTime(entry.startedAt)}',
                  style: pw.TextStyle(font: bold, fontSize: 10),
                ),
                if (entry.title != null) ...[
                  pw.SizedBox(height: 4),
                  pw.Text(
                    entry.title!,
                    style: pw.TextStyle(font: regular, fontSize: 10),
                  ),
                ],
                if (entry.source != null) ...[
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'Źródło: ${entry.source}',
                    style: pw.TextStyle(font: regular, fontSize: 9),
                  ),
                ],
                if (entry.note != null) ...[
                  pw.SizedBox(height: 3),
                  pw.Text(
                    entry.note!,
                    style: pw.TextStyle(font: regular, fontSize: 9),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    ),
  );

  return document.save();
}

String _formatDateTime(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}.${value.month.toString().padLeft(2, '0')}.${value.year} '
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
