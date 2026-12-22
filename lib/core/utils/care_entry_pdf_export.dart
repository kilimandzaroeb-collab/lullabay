import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../data/models/care_entry.dart';

/// Creates and shares a PDF only after the user explicitly chooses to export.
/// The journal itself remains stored locally on the device.
Future<void> exportCareEntriesToPdf(List<CareEntry> entries) async {
  await Printing.sharePdf(
    bytes: await buildCareEntriesPdfBytes(entries),
    filename: 'lullabay-dziennik-opieki.pdf',
  );
}

/// Separates PDF generation from the platform share sheet for smoke testing.
@visibleForTesting
Future<Uint8List> buildCareEntriesPdfBytes(List<CareEntry> entries) async {
  final regular = pw.Font.ttf(
    await rootBundle.load('assets/fonts/Inter-Regular.ttf'),
  );
  final bold = pw.Font.ttf(
    await rootBundle.load('assets/fonts/Inter-Bold.ttf'),
  );
  final document = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
  );
  final ordered = [...entries]
    ..sort((a, b) => b.startedAt.compareTo(a.startedAt));

  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      maxPages: 500,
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
              'Lullabay · Prywatny dziennik opieki',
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
          'Prywatny dziennik opieki',
          style: pw.TextStyle(font: bold, fontSize: 22),
        ),
        pw.SizedBox(height: 6),
        pw.Text(
          'Eksport zawiera wyłącznie wpisy zapisane przez użytkownika. '
          'Nie jest diagnozą ani oceną zdrowia.',
          style: pw.TextStyle(font: regular, fontSize: 9),
        ),
        pw.SizedBox(height: 18),
        if (ordered.isEmpty)
          pw.Text('Brak zapisanych wpisów.', style: pw.TextStyle(font: regular))
        else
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
                    '${entry.type.label} • ${_dateTime(entry.startedAt)}',
                    style: pw.TextStyle(font: bold, fontSize: 11),
                  ),
                  if (_summary(entry).isNotEmpty) ...[
                    pw.SizedBox(height: 4),
                    pw.Text(
                      _summary(entry),
                      style: pw.TextStyle(font: regular, fontSize: 9),
                    ),
                  ],
                  if (entry.note != null) ...[
                    pw.SizedBox(height: 4),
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

String _summary(CareEntry entry) {
  final parts = <String>[];
  if (entry.title != null) parts.add(entry.title!);
  if (entry.category != null) parts.add(_categoryLabel(entry.category!));
  if (entry.feedingMethods.isNotEmpty) {
    parts.add(entry.feedingMethods.map(_feedingLabel).join(', '));
  }
  if (entry.breastSides.isNotEmpty) {
    parts.add('Strona: ${entry.breastSides.map(_sideLabel).join(', ')}');
  }
  if (entry.amount != null) {
    parts.add('${_number(entry.amount!)} ${entry.unit ?? ''}'.trim());
  }
  if (entry.durationSeconds != null) {
    parts.add('Czas zapisu: ${_duration(entry.durationSeconds!)}');
  }
  if (entry.endedAt != null) parts.add('Koniec: ${_dateTime(entry.endedAt!)}');
  if (entry.source != null) parts.add('Wprowadził/a lub miejsce: ${entry.source}');
  return parts.join(' • ');
}

String _feedingLabel(String value) => switch (value) {
      'breastfeeding' => 'Karmienie piersią',
      'expressed_milk' => 'Mleko odciągnięte',
      'formula' => 'Mieszanka',
      'other' => 'Inny rodzaj',
      _ => value,
    };

String _sideLabel(String value) => switch (value) {
      'left' => 'lewa',
      'right' => 'prawa',
      'both' => 'obie',
      _ => value,
    };

String _categoryLabel(String value) => switch (value) {
      'nap' => 'Drzemka',
      'night' => 'Sen nocny',
      'wet' => 'Mocz',
      'stool' => 'Stolec',
      'both' => 'Mocz i stolec',
      'weight' => 'Waga',
      'length' => 'Długość',
      'head' => 'Obwód głowy',
      'temperature' => 'Temperatura',
      'other' => 'Inne',
      _ => value,
    };

String _number(double value) =>
    value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toString();

String _duration(int seconds) {
  final minutes = seconds ~/ 60;
  final remainingSeconds = seconds % 60;
  return '${minutes} min ${remainingSeconds.toString().padLeft(2, '0')} s';
}

String _dateTime(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}.${value.month.toString().padLeft(2, '0')}.${value.year} '
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
