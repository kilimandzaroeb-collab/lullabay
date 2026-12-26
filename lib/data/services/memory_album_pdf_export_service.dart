import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/care_entry.dart';
import '../models/memory_album_page.dart';

/// Local-only C6 PDF builder and explicit system-share handoff.
class MemoryAlbumPdfExportService {
  static const maximumPhotoBytes = 40 * 1024 * 1024;
  static const maximumPhotoPixels = 20 * 1000 * 1000;
  static const maximumPhotoDimension = 1800;
  static const maximumPhotoPages = 12;
  static const maximumAlbumPages = 30;

  /// Re-encodes a user-selected image as a bounded JPEG and removes EXIF,
  /// embedded text, and ICC metadata before the image can enter the PDF.
  @visibleForTesting
  static Uint8List sanitizePhotoBytes(Uint8List input) {
    if (input.isEmpty || input.length > maximumPhotoBytes) {
      throw const FormatException(
        'Plik zdjęcia jest pusty albo przekracza limit 40 MB.',
      );
    }

    final previousMaxPixels = img.Decoder.defaultMaxPixels;
    img.Image? decoded;
    try {
      img.Decoder.defaultMaxPixels = maximumPhotoPixels;
      decoded = img.decodeImage(input, frame: 0);
    } catch (_) {
      throw const FormatException(
        'Nie udało się odczytać zdjęcia. Wybierz JPEG lub PNG o mniejszej rozdzielczości.',
      );
    } finally {
      img.Decoder.defaultMaxPixels = previousMaxPixels;
    }
    if (decoded == null) {
      throw const FormatException(
        'Nieobsługiwany format zdjęcia. Wybierz JPEG lub PNG.',
      );
    }

    try {
      final oriented = img.bakeOrientation(decoded);
      final longestSide = math.max(oriented.width, oriented.height);
      final scale = math.min(1.0, maximumPhotoDimension / longestSide);
      final width = math.max(1, (oriented.width * scale).round()).toInt();
      final height = math.max(1, (oriented.height * scale).round()).toInt();
      final normalized = width == oriented.width && height == oriented.height
          ? oriented
          : img.copyResize(
              oriented,
              width: width,
              height: height,
              interpolation: img.Interpolation.average,
            );

      // Keep the visible orientation but discard GPS, timestamps, device
      // identifiers, thumbnails, comments, and other embedded metadata.
      normalized
        ..exif = img.ExifData()
        ..iccProfile = null
        ..textData = null
        ..backgroundColor = img.ColorRgb8(255, 255, 255);

      return img.encodeJpg(
        normalized,
        quality: 86,
        chroma: img.JpegChroma.yuv420,
      );
    } catch (_) {
      throw const FormatException(
        'Nie udało się przygotować zdjęcia do lokalnego PDF.',
      );
    }
  }

  Future<Uint8List> buildPdfBytes({
    required String title,
    required List<MemoryAlbumPage> pages,
  }) async {
    if (pages.any(
      (page) => page.journalEntryType == CareEntryType.medication,
    )) {
      throw ArgumentError.value(
        pages,
        'pages',
        'Wpisy o lekach nie mogą trafić do albumu.',
      );
    }
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) {
      throw ArgumentError.value(title, 'title', 'Album wymaga tytułu.');
    }
    if (pages.isEmpty) {
      throw ArgumentError.value(
        pages,
        'pages',
        'Wybierz co najmniej jedną stronę.',
      );
    }
    if (pages.length > maximumAlbumPages) {
      throw ArgumentError.value(
        pages.length,
        'pages',
        'Album może zawierać maksymalnie $maximumAlbumPages stron.',
      );
    }
    if (pages.where((page) => page.hasPhoto).length > maximumPhotoPages) {
      throw ArgumentError.value(
        pages.length,
        'pages',
        'Album może zawierać maksymalnie $maximumPhotoPages zdjęć.',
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
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => pw.Column(
          mainAxisAlignment: pw.MainAxisAlignment.center,
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Lullabay · album wspomnień',
              style: pw.TextStyle(font: bold, fontSize: 12),
            ),
            pw.SizedBox(height: 24),
            pw.Text(cleanTitle, style: pw.TextStyle(font: bold, fontSize: 28)),
            pw.SizedBox(height: 12),
            pw.Text(
              'Wybrane przez Ciebie zdjęcia i wpisy z Dziennika. '
              'Nie importujemy notatek z Dziennika ani dokładnych lokalizacji; wpisy o lekach są wykluczone.',
              style: pw.TextStyle(font: regular, fontSize: 11),
            ),
            pw.SizedBox(height: 28),
            pw.Text(
              '${pages.length} ${_pageCountLabel(pages.length)}',
              style: pw.TextStyle(font: regular, fontSize: 10),
            ),
          ],
        ),
      ),
    );

    for (var index = 0; index < pages.length; index++) {
      final page = pages[index];
      if (page.caption.trim().length > 500) {
        throw ArgumentError.value(
          page.caption.length,
          'caption',
          'Opis jednej strony nie może przekraczać 500 znaków.',
        );
      }
      final photoBytes = page.sanitizedJpegBytes;
      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    page.sourceLabel,
                    style: pw.TextStyle(font: bold, fontSize: 13),
                  ),
                  if (page.occurredAt != null)
                    pw.Text(
                      _formatDate(page.occurredAt!),
                      style: pw.TextStyle(font: regular, fontSize: 9),
                    ),
                ],
              ),
              pw.SizedBox(height: 12),
              if (photoBytes != null)
                pw.Expanded(
                  child: pw.Container(
                    alignment: pw.Alignment.center,
                    width: double.infinity,
                    padding: const pw.EdgeInsets.all(8),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.grey100,
                      borderRadius: const pw.BorderRadius.all(
                        pw.Radius.circular(8),
                      ),
                    ),
                    child: pw.Image(
                      pw.MemoryImage(photoBytes),
                      fit: pw.BoxFit.contain,
                    ),
                  ),
                )
              else
                pw.Expanded(
                  child: pw.Container(
                    alignment: pw.Alignment.center,
                    width: double.infinity,
                    padding: const pw.EdgeInsets.all(28),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.grey100,
                      borderRadius: const pw.BorderRadius.all(
                        pw.Radius.circular(8),
                      ),
                    ),
                    child: pw.Text(
                      page.sourceLabel,
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(font: bold, fontSize: 24),
                    ),
                  ),
                ),
              if (page.caption.trim().isNotEmpty) ...[
                pw.SizedBox(height: 12),
                pw.Text(
                  page.caption.trim(),
                  style: pw.TextStyle(font: regular, fontSize: 11),
                ),
              ],
              pw.SizedBox(height: 10),
              pw.Text(
                '${index + 1} / ${pages.length}',
                textAlign: pw.TextAlign.right,
                style: pw.TextStyle(font: regular, fontSize: 8),
              ),
            ],
          ),
        ),
      );
    }

    return document.save();
  }

  Future<List<Uint8List>> rasterPdfPages(Uint8List pdfBytes) async {
    final pageImages = <Uint8List>[];
    await for (final page in Printing.raster(pdfBytes, dpi: 72)) {
      pageImages.add(await page.toPng());
    }
    return pageImages;
  }

  Future<void> sharePdf(Uint8List pdfBytes) async {
    await Printing.sharePdf(
      bytes: pdfBytes,
      filename: 'lullabay-album-wspomnien.pdf',
    );
  }

  static String _formatDate(DateTime value) {
    final local = value.toLocal();
    return '${local.day.toString().padLeft(2, '0')}.${local.month.toString().padLeft(2, '0')}.${local.year}';
  }

  static String _pageCountLabel(int count) => switch (count) {
    1 => 'strona',
    2 || 3 || 4 => 'strony',
    _ => 'stron',
  };
}
