import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class SupportShareCardSlide {
  final String title;
  final String body;

  const SupportShareCardSlide({required this.title, required this.body});
}

/// Creates a three-page, user-reviewed PDF. No profile or journal data is
/// accepted by this API; sharing starts only after an explicit user action.
Future<void> shareSupportCardPdf({
  required List<SupportShareCardSlide> slides,
}) async {
  await Printing.sharePdf(
    bytes: await buildSupportShareCardPdfBytes(slides: slides),
    filename: 'lullabay-karta-dla-osoby-wspierajacej.pdf',
  );
}

@visibleForTesting
Future<Uint8List> buildSupportShareCardPdfBytes({
  required List<SupportShareCardSlide> slides,
}) async {
  if (slides.length != 3) {
    throw ArgumentError.value(slides.length, 'slides', 'Wymagane są 3 slajdy.');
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

  for (var index = 0; index < slides.length; index++) {
    final slide = slides[index];
    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(36),
        build: (context) => pw.Container(
          width: double.infinity,
          height: double.infinity,
          padding: const pw.EdgeInsets.all(30),
          decoration: pw.BoxDecoration(
            color: PdfColors.white,
            border: pw.Border.all(color: PdfColors.green700, width: 1.2),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'LULLABAY · KARTA DO ROZMOWY',
                    style: pw.TextStyle(
                      font: bold,
                      fontSize: 10,
                      color: PdfColors.green800,
                    ),
                  ),
                  pw.Text(
                    '${index + 1} / 3',
                    style: pw.TextStyle(font: regular, fontSize: 10),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    slide.title.trim(),
                    style: pw.TextStyle(
                      font: bold,
                      fontSize: 30,
                      color: PdfColors.blueGrey900,
                    ),
                  ),
                  pw.SizedBox(height: 18),
                  pw.Text(
                    slide.body.trim(),
                    style: pw.TextStyle(
                      font: regular,
                      fontSize: 20,
                      lineSpacing: 6,
                      color: PdfColors.blueGrey800,
                    ),
                  ),
                ],
              ),
              pw.Text(
                'Możesz wrócić do tej rozmowy we własnym tempie.',
                style: pw.TextStyle(
                  font: regular,
                  fontSize: 10,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  return document.save();
}
