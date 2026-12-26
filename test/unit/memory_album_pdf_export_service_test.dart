import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:lullabay/data/models/care_entry.dart';
import 'package:lullabay/data/models/memory_album_page.dart';
import 'package:lullabay/data/services/memory_album_pdf_export_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('re-encodes selected photos and strips EXIF/GPS metadata', () {
    final source = img.Image(width: 4, height: 3);
    source.exif.imageIfd['ImageDescription'] = 'private-note';
    source.exif.gpsIfd['GPSLatitudeRef'] = 'N';
    source.exif.gpsIfd['GPSLongitudeRef'] = 'E';
    final input = img.encodeJpg(source, quality: 92);

    final sanitized = MemoryAlbumPdfExportService.sanitizePhotoBytes(
      Uint8List.fromList(input),
    );
    final decoded = img.decodeJpg(sanitized);

    expect(decoded, isNotNull);
    expect(decoded!.width, lessThanOrEqualTo(1800));
    expect(decoded.height, lessThanOrEqualTo(1800));
    expect(decoded.exif.imageIfd['ImageDescription'], isNull);
    expect(decoded.exif.gpsIfd.isEmpty, isTrue);
    expect(decoded.textData, isNull);
    expect(decoded.iccProfile, isNull);
  });

  test('rejects empty, too large, or unrecognized image input', () {
    expect(
      () => MemoryAlbumPdfExportService.sanitizePhotoBytes(Uint8List(0)),
      throwsFormatException,
    );
    expect(
      () => MemoryAlbumPdfExportService.sanitizePhotoBytes(
        Uint8List(MemoryAlbumPdfExportService.maximumPhotoBytes + 1),
      ),
      throwsFormatException,
    );
    expect(
      () => MemoryAlbumPdfExportService.sanitizePhotoBytes(
        Uint8List.fromList([1, 2, 3, 4, 5]),
      ),
      throwsFormatException,
    );
  });

  test(
    'builds only supplied pages and rejects empty or medicine drafts',
    () async {
      final service = MemoryAlbumPdfExportService();
      final image = img.Image(width: 3, height: 2);
      final jpg = MemoryAlbumPdfExportService.sanitizePhotoBytes(
        Uint8List.fromList(img.encodeJpg(image)),
      );
      final bytes = await service.buildPdfBytes(
        title: 'Nasze chwile',
        pages: [
          MemoryAlbumPage(
            id: 'photo-1',
            sourceLabel: 'Zdjęcie 1',
            sanitizedJpegBytes: jpg,
            caption: 'Pierwszy wspólny spacer',
          ),
          MemoryAlbumPage(
            id: 'journal-1',
            sourceLabel: 'Karmienie',
            occurredAt: DateTime(2026, 12, 12),
            caption: 'Dodałam ten podpis sama.',
          ),
        ],
      );

      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(1000));
      await expectLater(
        service.buildPdfBytes(title: 'Pusty', pages: const []),
        throwsArgumentError,
      );
      await expectLater(
        service.buildPdfBytes(
          title: 'Prywatny album',
          pages: [
            MemoryAlbumPage(
              id: 'journal-medication',
              sourceLabel: 'Lek',
              occurredAt: DateTime(2026, 12, 12),
              journalEntryType: CareEntryType.medication,
            ),
          ],
        ),
        throwsArgumentError,
      );
    },
  );
}
