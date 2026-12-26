import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:lullabay/data/models/care_entry.dart';
import 'package:lullabay/data/models/memory_album_page.dart';
import 'package:lullabay/data/services/memory_album_pdf_export_service.dart';
import 'package:lullabay/data/services/memory_album_photo_picker.dart';
import 'package:lullabay/presentation/screens/memory_album_screen.dart';

class _FakePhotoPicker implements MemoryAlbumPhotoPicker {
  _FakePhotoPicker(this.photos);

  final List<XFile> photos;

  @override
  Future<List<XFile>> pickImages({required int limit}) async =>
      photos.take(limit).toList();

  @override
  Future<List<XFile>> retrieveLostImages() async => const [];
}

class _FakePdfExportService extends MemoryAlbumPdfExportService {
  _FakePdfExportService(this.previewPages);

  final List<Uint8List> previewPages;
  int buildCalls = 0;
  int rasterCalls = 0;
  int shareCalls = 0;

  @override
  Future<Uint8List> buildPdfBytes({
    required String title,
    required List<MemoryAlbumPage> pages,
  }) async {
    buildCalls++;
    return Uint8List.fromList(const [0x25, 0x50, 0x44, 0x46]);
  }

  @override
  Future<List<Uint8List>> rasterPdfPages(Uint8List pdfBytes) async {
    rasterCalls++;
    return previewPages;
  }

  @override
  Future<void> sharePdf(Uint8List pdfBytes) async {
    shareCalls++;
  }
}

void _useTallSurface(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1080, 2600);
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'starts with no journal rows selected, hides medicine entries, and omits source details',
    (tester) async {
      _useTallSurface(tester);
      final journal = [
        CareEntry(
          id: 'medication-private',
          type: CareEntryType.medication,
          startedAt: DateTime(2026, 12, 10, 9),
          title: 'Private medicine name',
          note: 'Sensitive medical note',
          source: 'Exact street address',
        ),
        CareEntry(
          id: 'feeding-private',
          type: CareEntryType.feeding,
          startedAt: DateTime(2026, 12, 11, 9),
          title: 'Do not copy this title',
          note: 'Do not copy this note',
          source: 'Do not copy this location',
        ),
      ];
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: MemoryAlbumScreen(
              journalEntries: journal,
              photoPicker: _FakePhotoPicker(const []),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Album wspomnień'), findsWidgets);
      expect(find.text('Lek'), findsNothing);
      expect(find.text('Karmienie'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('album-entry-medication-private')),
        findsNothing,
      );
      expect(find.text('Private medicine name'), findsNothing);
      expect(find.text('Sensitive medical note'), findsNothing);
      expect(find.text('Exact street address'), findsNothing);
      expect(find.text('Do not copy this title'), findsNothing);
      expect(find.text('Do not copy this note'), findsNothing);
      expect(find.text('Do not copy this location'), findsNothing);
      expect(find.text('Strony albumu · 0/30'), findsOneWidget);

      final feedingEntry = find.byKey(
        const ValueKey('album-entry-feeding-private'),
      );
      await tester.tap(feedingEntry);
      await tester.pump();

      expect(find.text('Strony albumu · 1/30'), findsOneWidget);
      expect(find.textContaining('Karmienie ·'), findsOneWidget);

      final captionField = find.byKey(
        const ValueKey('album-caption-journal:feeding-private'),
      );
      await tester.enterText(captionField, 'Podpis wybrany przeze mnie');
      await tester.pump();
      expect(find.text('Podpis wybrany przeze mnie'), findsOneWidget);

      final previewButton = find.widgetWithText(
        FilledButton,
        'Podgląd i PDF (1)',
      );
      expect(tester.widget<FilledButton>(previewButton).onPressed, isNotNull);
    },
  );

  testWidgets('adds a photo only after an explicit picker action', (
    tester,
  ) async {
    _useTallSurface(tester);
    final sample = img.Image(width: 3, height: 2);
    final photoBytes = Uint8List.fromList(img.encodeJpg(sample));
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: MemoryAlbumScreen(
            journalEntries: const [],
            photoPicker: _FakePhotoPicker([
              XFile.fromData(photoBytes, name: 'private_filename.jpg'),
            ]),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Zdjęcie 1'), findsNothing);
    final pickerButton = find.textContaining('Wybierz zdjęcia z urządzenia');
    await tester.tap(pickerButton);
    await tester.pumpAndSettle();

    expect(find.text('Zdjęcie 1'), findsOneWidget);
    expect(find.text('Strony albumu · 1/30'), findsOneWidget);
    expect(find.text('private_filename.jpg'), findsNothing);
  });

  testWidgets(
    'requires reviewing the full PDF and a separate confirmation before sharing',
    (tester) async {
      _useTallSurface(tester);
      final previewPng = Uint8List.fromList(
        img.encodePng(img.Image(width: 2, height: 3)),
      );
      final exportService = _FakePdfExportService([previewPng, previewPng]);
      final journal = [
        CareEntry(
          id: 'feeding-to-preview',
          type: CareEntryType.feeding,
          startedAt: DateTime(2026, 12, 11, 9),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: MemoryAlbumScreen(
              journalEntries: journal,
              photoPicker: _FakePhotoPicker(const []),
              exportService: exportService,
            ),
          ),
        ),
      );
      await tester.pump();

      final entry = find.byKey(
        const ValueKey('album-entry-feeding-to-preview'),
      );
      await tester.tap(entry);
      await tester.pump();

      final previewButton = find.widgetWithText(
        FilledButton,
        'Podgląd i PDF (1)',
      );
      await tester.tap(previewButton);
      await tester.pumpAndSettle();

      expect(exportService.buildCalls, 1);
      expect(exportService.rasterCalls, 1);
      expect(exportService.shareCalls, 0);
      expect(find.text('Podgląd całego PDF · 2 stron'), findsOneWidget);
      expect(find.text('Strona 1 z 2'), findsOneWidget);
      expect(find.text('Strona 2 z 2'), findsOneWidget);

      final openSheetButton = find.widgetWithText(
        FilledButton,
        'Otwórz arkusz',
      );
      expect(tester.widget<FilledButton>(openSheetButton).onPressed, isNull);
      await tester.tap(
        find.text('Przejrzałem cały PDF i chcę otworzyć udostępnianie.'),
      );
      await tester.pump();
      expect(tester.widget<FilledButton>(openSheetButton).onPressed, isNotNull);

      await tester.tap(openSheetButton);
      await tester.pumpAndSettle();
      expect(find.text('Udostępnić kopię albumu?'), findsOneWidget);
      expect(exportService.shareCalls, 0);

      await tester.tap(find.text('Anuluj'));
      await tester.pumpAndSettle();
      expect(exportService.shareCalls, 0);

      await tester.tap(previewButton);
      await tester.pumpAndSettle();
      expect(exportService.buildCalls, 2);
      expect(exportService.shareCalls, 0);

      await tester.tap(
        find.text('Przejrzałem cały PDF i chcę otworzyć udostępnianie.'),
      );
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Otwórz arkusz'));
      await tester.pumpAndSettle();
      expect(find.text('Udostępnić kopię albumu?'), findsOneWidget);
      expect(exportService.shareCalls, 0);

      await tester.tap(find.widgetWithText(FilledButton, 'Otwórz arkusz'));
      await tester.pumpAndSettle();
      expect(exportService.shareCalls, 1);
    },
  );
}
