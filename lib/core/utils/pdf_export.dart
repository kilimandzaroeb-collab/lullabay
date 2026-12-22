import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../data/sources/module_json_loader.dart';

/// Exports every stage of a locally stored learning module as a multi-page PDF.
/// Sharing only starts after the user explicitly taps the export action.
Future<void> exportModuleToPdf({required ModuleContent module}) async {
  final moduleId = module.moduleId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '-');
  await Printing.sharePdf(
    bytes: await buildModulePdfBytes(module: module),
    filename: 'lullabay-$moduleId.pdf',
  );
}

/// Builds the document separately from the platform share sheet so that PDF
/// generation can be smoke-tested without invoking a device sharing plugin.
@visibleForTesting
Future<Uint8List> buildModulePdfBytes({required ModuleContent module}) async {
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
      margin: const pw.EdgeInsets.all(38),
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
              'Lullabay · ${module.title}',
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
          module.title,
          style: pw.TextStyle(font: bold, fontSize: 24),
        ),
        if (module.description.trim().isNotEmpty) ...[
          pw.SizedBox(height: 8),
          pw.Text(
            module.description,
            style: pw.TextStyle(font: regular, fontSize: 10),
          ),
        ],
        for (final stage in module.stages) ...[
          pw.SizedBox(height: 20),
          pw.Text(
            stage.title,
            style: pw.TextStyle(font: bold, fontSize: 16),
          ),
          if (stage.weekRange != null || stage.ageRange != null) ...[
            pw.SizedBox(height: 4),
            pw.Text(
              'Zakres: ${stage.weekRange ?? stage.ageRange}',
              style: pw.TextStyle(font: bold, fontSize: 9),
            ),
          ],
          if (stage.content.trim().isNotEmpty) ...[
            pw.SizedBox(height: 8),
            pw.Text(
              stage.content,
              style: pw.TextStyle(font: regular, fontSize: 10),
            ),
          ],
          if (stage.bodyChanges.isNotEmpty) ...[
            pw.SizedBox(height: 8),
            pw.Text(
              'Zmiany w ciele i samopoczuciu',
              style: pw.TextStyle(font: bold, fontSize: 11),
            ),
            for (final item in stage.bodyChanges)
              pw.Text(
                '– $item',
                style: pw.TextStyle(font: regular, fontSize: 10),
              ),
          ],
          if (stage.curiosities.isNotEmpty) ...[
            pw.SizedBox(height: 8),
            pw.Text('Ciekawostki', style: pw.TextStyle(font: bold, fontSize: 11)),
            for (final item in stage.curiosities)
              pw.Text(
                '– $item',
                style: pw.TextStyle(font: regular, fontSize: 10),
              ),
          ],
          if (stage.tips.isNotEmpty) ...[
            pw.SizedBox(height: 8),
            pw.Text('Wskazówki', style: pw.TextStyle(font: bold, fontSize: 11)),
            for (final item in stage.tips)
              pw.Text(
                '– $item',
                style: pw.TextStyle(font: regular, fontSize: 10),
              ),
          ],
          if (stage.referenceBooks.isNotEmpty) ...[
            pw.SizedBox(height: 6),
            pw.Text(
              'Źródła etapu: ${stage.referenceBooks.join('; ')}',
              style: pw.TextStyle(font: regular, fontSize: 8),
            ),
          ],
        ],
        if (module.referenceBooks.isNotEmpty) ...[
          pw.SizedBox(height: 20),
          pw.Text('Źródła modułu', style: pw.TextStyle(font: bold, fontSize: 12)),
          for (final reference in module.referenceBooks)
            pw.Text(
              '– $reference',
              style: pw.TextStyle(font: regular, fontSize: 9),
            ),
        ],
        pw.SizedBox(height: 18),
        pw.Text(
          'Materiał edukacyjny Lullabay. Nie zastępuje indywidualnej konsultacji ze specjalistą.',
          style: pw.TextStyle(font: regular, fontSize: 8),
        ),
      ],
    ),
  );

  return document.save();
}
