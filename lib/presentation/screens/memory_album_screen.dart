import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/design/colors.dart';
import '../../core/design/typography.dart';
import '../../core/providers/care_entry_provider.dart';
import '../../data/models/care_entry.dart';
import '../../data/models/memory_album_page.dart';
import '../../data/services/memory_album_pdf_export_service.dart';
import '../../data/services/memory_album_photo_picker.dart';

class MemoryAlbumScreen extends ConsumerStatefulWidget {
  final List<CareEntry>? journalEntries;
  final MemoryAlbumPhotoPicker? photoPicker;
  final MemoryAlbumPdfExportService? exportService;

  const MemoryAlbumScreen({
    super.key,
    this.journalEntries,
    this.photoPicker,
    this.exportService,
  });

  @override
  ConsumerState<MemoryAlbumScreen> createState() => _MemoryAlbumScreenState();
}

class _MemoryAlbumScreenState extends ConsumerState<MemoryAlbumScreen> {
  late final MemoryAlbumPhotoPicker _photoPicker;
  late final MemoryAlbumPdfExportService _exportService;

  final _titleController = TextEditingController(text: 'Album wspomnień');
  final _random = Random.secure();
  final Set<String> _selectedJournalIds = <String>{};
  final List<MemoryAlbumPage> _pages = <MemoryAlbumPage>[];

  bool _isPickingPhotos = false;
  bool _isPreparingPdf = false;
  String? _notice;

  int get _photoCount => _pages.where((page) => page.hasPhoto).length;
  bool get _canBuildPdf =>
      _pages.isNotEmpty &&
      _titleController.text.trim().isNotEmpty &&
      !_isPreparingPdf &&
      !_isPickingPhotos;

  @override
  void initState() {
    super.initState();
    _photoPicker = widget.photoPicker ?? SystemMemoryAlbumPhotoPicker();
    _exportService = widget.exportService ?? MemoryAlbumPdfExportService();
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      unawaited(_recoverLostPhotos());
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _recoverLostPhotos() async {
    try {
      final recovered = await _photoPicker.retrieveLostImages();
      if (recovered.isEmpty || !mounted) return;
      final addRecovered = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Odzyskane zdjęcia'),
          content: Text(
            'System przywrócił ${recovered.length} wybranych zdjęć po ponownym otwarciu aplikacji. Dodać je do tego nowego albumu?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Pomiń'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Dodaj zdjęcia'),
            ),
          ],
        ),
      );
      if (addRecovered == true && mounted) {
        await _addPhotoFiles(recovered);
      }
    } catch (_) {
      if (mounted) {
        _showMessage(
          'Nie udało się odzyskać zdjęć z poprzedniego wyboru. Możesz wybrać je ponownie.',
        );
      }
    }
  }

  String _newId() =>
      'photo_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(1 << 32)}';

  String _journalPageId(String entryId) => 'journal:$entryId';

  String _formatDate(DateTime value) {
    final local = value.toLocal();
    return '${local.day.toString().padLeft(2, '0')}.${local.month.toString().padLeft(2, '0')}.${local.year}';
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickPhotos() async {
    if (_isPickingPhotos) return;
    final remainingPhotos =
        MemoryAlbumPdfExportService.maximumPhotoPages - _photoCount;
    final remainingPages =
        MemoryAlbumPdfExportService.maximumAlbumPages - _pages.length;
    final limit = min(remainingPhotos, remainingPages);
    if (limit <= 0) {
      _showMessage('Album osiągnął limit zdjęć lub stron.');
      return;
    }

    setState(() {
      _isPickingPhotos = true;
      _notice = null;
    });
    try {
      final files = await _photoPicker.pickImages(limit: limit);
      if (files.isNotEmpty) await _addPhotoFiles(files, limit: limit);
    } catch (_) {
      _showMessage('Nie udało się wybrać zdjęć. Możesz spróbować ponownie.');
    } finally {
      if (mounted) setState(() => _isPickingPhotos = false);
    }
  }

  Future<void> _addPhotoFiles(List<XFile> files, {int? limit}) async {
    final remainingPhotos =
        MemoryAlbumPdfExportService.maximumPhotoPages - _photoCount;
    final remainingPages =
        MemoryAlbumPdfExportService.maximumAlbumPages - _pages.length;
    final allowed = min(
      files.length,
      min(limit ?? remainingPhotos, min(remainingPhotos, remainingPages)),
    );
    var skipped = files.length - allowed;
    final newPages = <MemoryAlbumPage>[];

    for (final file in files.take(allowed)) {
      try {
        final rawBytes = await file.readAsBytes();
        final jpegBytes = MemoryAlbumPdfExportService.sanitizePhotoBytes(
          rawBytes,
        );
        newPages.add(
          MemoryAlbumPage(
            id: _newId(),
            sourceLabel: 'Zdjęcie ${_photoCount + newPages.length + 1}',
            sanitizedJpegBytes: jpegBytes,
          ),
        );
      } catch (_) {
        skipped++;
      }
    }

    if (!mounted) return;
    if (newPages.isNotEmpty) {
      setState(() => _pages.addAll(newPages));
    }
    if (skipped > 0) {
      _showMessage(
        '$skipped zdjęć pominięto: album ma limity rozmiaru/liczby stron albo plik nie jest obsługiwanym obrazem.',
      );
    }
  }

  void _onJournalEntryChanged(CareEntry entry, bool selected) {
    if (entry.type == CareEntryType.medication) return;
    final pageId = _journalPageId(entry.id);
    if (selected &&
        _pages.length >= MemoryAlbumPdfExportService.maximumAlbumPages) {
      _showMessage(
        'Album może zawierać maksymalnie ${MemoryAlbumPdfExportService.maximumAlbumPages} stron.',
      );
      return;
    }

    setState(() {
      if (selected) {
        _selectedJournalIds.add(entry.id);
        _pages.add(
          MemoryAlbumPage(
            id: pageId,
            sourceLabel: entry.type.label,
            occurredAt: entry.startedAt,
            journalEntryType: entry.type,
          ),
        );
      } else {
        _selectedJournalIds.remove(entry.id);
        _pages.removeWhere((page) => page.id == pageId);
      }
    });
  }

  void _updateCaption(String pageId, String caption) {
    final index = _pages.indexWhere((page) => page.id == pageId);
    if (index < 0) return;
    _pages[index] = _pages[index].copyWith(caption: caption);
  }

  void _movePage(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _pages.length) return;
    setState(() {
      final page = _pages.removeAt(index);
      _pages.insert(target, page);
    });
  }

  void _removePage(MemoryAlbumPage page) {
    setState(() {
      _pages.removeWhere((entry) => entry.id == page.id);
      if (page.id.startsWith('journal:')) {
        _selectedJournalIds.remove(page.id.substring('journal:'.length));
      }
    });
  }

  Future<void> _previewAndSharePdf() async {
    if (!_canBuildPdf) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isPreparingPdf = true;
      _notice = null;
    });

    try {
      final bytes = await _exportService.buildPdfBytes(
        title: _titleController.text.trim(),
        pages: List.unmodifiable(_pages),
      );
      final pageImages = await _exportService.rasterPdfPages(bytes);
      if (!mounted) return;
      if (pageImages.isEmpty) {
        throw StateError('Podgląd PDF nie zawiera stron.');
      }

      var reviewed = false;
      final shouldShare = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            final previewHeight =
                (MediaQuery.of(dialogContext).size.height * 0.55)
                    .clamp(280.0, 520.0)
                    .toDouble();
            return AlertDialog(
              title: Text('Podgląd całego PDF · ${pageImages.length} stron'),
              content: SizedBox(
                width: 520,
                height: previewHeight,
                child: Column(
                  children: [
                    Text(
                      'Przejrzyj wszystkie strony. PDF zawiera tylko wybrane pozycje i opisane przez Ciebie podpisy.',
                      style: LullabayTypography.labelSmall.copyWith(
                        color: context.lullabayColors.mutedText,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        itemCount: pageImages.length,
                        itemBuilder: (context, index) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Strona ${index + 1} z ${pageImages.length}',
                                  style: LullabayTypography.labelSmall.copyWith(
                                    color: context.lullabayColors.leaf,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 5),
                              Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  border: Border.all(
                                    color: context.lullabayColors.border,
                                  ),
                                ),
                                child: InteractiveViewer(
                                  minScale: 1,
                                  maxScale: 4,
                                  child: Image.memory(
                                    pageImages[index],
                                    width: double.infinity,
                                    fit: BoxFit.fitWidth,
                                    filterQuality: FilterQuality.medium,
                                    semanticLabel:
                                        'Podgląd strony ${index + 1} z ${pageImages.length}; powiększ gestem',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: reviewed,
                      onChanged: (value) =>
                          setDialogState(() => reviewed = value ?? false),
                      title: const Text(
                        'Przejrzałem cały PDF i chcę otworzyć udostępnianie.',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Wróć do edycji'),
                ),
                FilledButton.icon(
                  onPressed: reviewed
                      ? () => Navigator.of(dialogContext).pop(true)
                      : null,
                  icon: const Icon(Icons.ios_share_outlined),
                  label: const Text('Otwórz arkusz'),
                ),
              ],
            );
          },
        ),
      );
      if (shouldShare != true || !mounted) return;

      final shareConfirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Udostępnić kopię albumu?'),
          content: const Text(
            'Otworzy się systemowy arkusz. Dopiero osobny wybór aplikacji lub odbiorcy przekazuje PDF poza Lullabay; wybrana osoba może zachować lub dalej przekazać kopię. Nie ma zewnętrznej drukarni ani automatycznego wysyłania.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Anuluj'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Otwórz arkusz'),
            ),
          ],
        ),
      );
      if (shareConfirmed != true || !mounted) return;
      await _exportService.sharePdf(bytes);
      if (mounted) {
        _showMessage(
          'Systemowy arkusz został zamknięty. Sam wybierasz, czy przekazać PDF dalej.',
        );
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Nie udało się przygotować podglądu całego PDF.');
      }
    } finally {
      if (mounted) setState(() => _isPreparingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entriesAsync = widget.journalEntries == null
        ? ref.watch(careEntriesProvider)
        : AsyncData(widget.journalEntries!);

    return Scaffold(
      backgroundColor: context.lullabayColors.sand,
      appBar: AppBar(
        title: const Text('Album wspomnień'),
        backgroundColor: context.lullabayColors.sand,
        foregroundColor: context.lullabayColors.charcoal,
        elevation: 0,
      ),
      body: SafeArea(
        child: entriesAsync.when(
          data: (entries) => _content(entries),
          loading: () => _content(const [], journalLoading: true),
          error: (_, __) => _content(const [], journalFailed: true),
        ),
      ),
    );
  }

  Widget _content(
    List<CareEntry> entries, {
    bool journalLoading = false,
    bool journalFailed = false,
  }) {
    final palette = context.lullabayColors;
    final sortedEntries = [
      ...entries.where((entry) => entry.type != CareEntryType.medication),
    ]..sort((a, b) => b.startedAt.compareTo(a.startedAt));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        _privacyCard(),
        if (_notice != null) ...[
          const SizedBox(height: 10),
          _noticeCard(_notice!),
        ],
        const SizedBox(height: 16),
        _sectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tytuł albumu',
                style: LullabayTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  color: palette.charcoal,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _titleController,
                maxLength: 80,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Nazwa albumu',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _isPickingPhotos ? null : _pickPhotos,
                  icon: _isPickingPhotos
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.photo_library_outlined),
                  label: Text(
                    _isPickingPhotos
                        ? 'Przygotowuję zdjęcia…'
                        : 'Wybierz zdjęcia z urządzenia ($_photoCount/${MemoryAlbumPdfExportService.maximumPhotoPages})',
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Zdjęcia są wybierane dopiero po dotknięciu przycisku, przetwarzane w pamięci urządzenia i nie są trwale kopiowane przez album.',
                style: LullabayTypography.labelSmall.copyWith(
                  color: palette.mutedText,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _sectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Wpisy z Dziennika',
                style: LullabayTypography.displayLarge.copyWith(
                  fontSize: 20,
                  color: palette.charcoal,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Nic nie jest zaznaczone z góry; wpisów o lekach nie można dodać. Z pozostałych wybranych wpisów użyjemy wyłącznie ogólnego rodzaju i daty — nie kopiujemy tytułu, notatki, ilości, źródła ani dokładnej lokalizacji.',
                style: LullabayTypography.labelSmall.copyWith(
                  color: palette.mutedText,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 8),
              if (journalLoading)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (journalFailed)
                _journalLoadError()
              else if (sortedEntries.isEmpty)
                Text(
                  'W Dzienniku nie ma jeszcze wpisów. Możesz utworzyć album tylko ze zdjęć.',
                  style: LullabayTypography.bodyMedium.copyWith(
                    color: palette.mutedText,
                  ),
                )
              else
                ...sortedEntries.map(_journalEntryTile),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _pagesSection(),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _canBuildPdf ? _previewAndSharePdf : null,
            icon: _isPreparingPdf
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.picture_as_pdf_outlined),
            label: Text(
              _isPreparingPdf
                  ? 'Przygotowuję podgląd…'
                  : 'Podgląd i PDF (${_pages.length})',
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Udostępnienie jest osobnym, dobrowolnym krokiem po podglądzie każdej strony. PDF nie jest automatycznie wysyłany ani przekazywany do drukarni.',
          textAlign: TextAlign.center,
          style: LullabayTypography.labelSmall.copyWith(
            color: palette.mutedText,
          ),
        ),
      ],
    );
  }

  Widget _privacyCard() {
    final palette = context.lullabayColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.mint,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.sage.withOpacity(0.65)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lock_outline_rounded, color: palette.primaryDark),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Album składasz samodzielnie',
                  style: LullabayTypography.bodyMedium.copyWith(
                    color: palette.charcoal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Nie ma automatycznego importu ani zaznaczania; wpisów o lekach nie można dodać. Po wyborze wpisu do PDF trafiają tylko jego ogólny typ i data — nie kopiujemy jego notatki, tytułu, ilości, źródła ani dokładnej lokalizacji. Własne podpisy albumu wpisujesz samodzielnie. Zdjęcia są zmniejszane i ponownie kodowane na tym urządzeniu, a metadane EXIF, w tym GPS, są usuwane.',
            style: LullabayTypography.bodyMedium.copyWith(
              color: palette.charcoal,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Album roboczy istnieje tylko w pamięci tego ekranu. Nie zapisujemy go w chmurze ani nie wysyłamy do drukarni. Dane Dziennika pozostają w jego dotychczasowym lokalnym magazynie, który nie jest szyfrowany osobno przez tę funkcję.',
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _journalEntryTile(CareEntry entry) {
    final isSelected = _selectedJournalIds.contains(entry.id);
    final isSensitive = _sensitiveEntryTypes.contains(entry.type);
    return Material(
      color: Colors.transparent,
      child: CheckboxListTile(
        key: ValueKey('album-entry-${entry.id}'),
        contentPadding: EdgeInsets.zero,
        value: isSelected,
        controlAffinity: ListTileControlAffinity.leading,
        onChanged: (selected) =>
            _onJournalEntryChanged(entry, selected ?? false),
        title: Text(entry.type.label),
        subtitle: Text(
          '${_formatDate(entry.startedAt)}${isSensitive ? ' · wybór wymaga Twojego zaznaczenia' : ''}',
        ),
      ),
    );
  }

  static const _sensitiveEntryTypes = <CareEntryType>{
    CareEntryType.healthVisit,
    CareEntryType.exam,
    CareEntryType.symptom,
    CareEntryType.measurement,
    CareEntryType.milkStorage,
  };

  Widget _journalLoadError() {
    final palette = context.lullabayColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Nie udało się wczytać wpisów. Album ze zdjęć nadal możesz przygotować.',
          style: LullabayTypography.bodyMedium.copyWith(
            color: palette.mutedText,
          ),
        ),
        TextButton(
          onPressed: () => ref.invalidate(careEntriesProvider),
          child: const Text('Wczytaj Dziennik ponownie'),
        ),
      ],
    );
  }

  Widget _pagesSection() {
    final palette = context.lullabayColors;
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Strony albumu · ${_pages.length}/${MemoryAlbumPdfExportService.maximumAlbumPages}',
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 20,
              color: palette.charcoal,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Możesz poprawić podpisy, zmienić kolejność i usunąć każdą stronę przed podglądem.',
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
            ),
          ),
          const SizedBox(height: 10),
          if (_pages.isEmpty)
            Text(
              'Dodaj zdjęcie albo zaznacz wpis z Dziennika. Nic nie trafi tu bez Twojego wyboru.',
              style: LullabayTypography.bodyMedium.copyWith(
                color: palette.mutedText,
              ),
            )
          else
            for (var index = 0; index < _pages.length; index++)
              _pageEditor(_pages[index], index),
        ],
      ),
    );
  }

  Widget _pageEditor(MemoryAlbumPage page, int index) {
    final palette = context.lullabayColors;
    return Container(
      key: ValueKey('album-page-${page.id}'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                page.hasPhoto
                    ? Icons.image_outlined
                    : Icons.event_note_outlined,
                color: palette.primaryDark,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  page.occurredAt == null
                      ? page.sourceLabel
                      : '${page.sourceLabel} · ${_formatDate(page.occurredAt!)}',
                  style: LullabayTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: palette.charcoal,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Przenieś wyżej',
                onPressed: index == 0 ? null : () => _movePage(index, -1),
                icon: const Icon(Icons.arrow_upward_rounded),
              ),
              IconButton(
                tooltip: 'Przenieś niżej',
                onPressed: index == _pages.length - 1
                    ? null
                    : () => _movePage(index, 1),
                icon: const Icon(Icons.arrow_downward_rounded),
              ),
              IconButton(
                tooltip: 'Usuń stronę z albumu',
                onPressed: () => _removePage(page),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          if (page.sanitizedJpegBytes != null) ...[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                page.sanitizedJpegBytes!,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  height: 180,
                  alignment: Alignment.center,
                  color: palette.sage.withOpacity(0.25),
                  child: const Text('Nie można wyświetlić tego zdjęcia.'),
                ),
              ),
            ),
          ],
          const SizedBox(height: 6),
          TextFormField(
            key: ValueKey('album-caption-${page.id}'),
            initialValue: page.caption,
            maxLength: 500,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (caption) => _updateCaption(page.id, caption),
            decoration: const InputDecoration(
              labelText: 'Podpis (opcjonalny)',
              hintText: 'Dodaj własny krótki opis',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({required Widget child}) {
    final palette = context.lullabayColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.border),
      ),
      child: child,
    );
  }

  Widget _noticeCard(String message) {
    final palette = context.lullabayColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Text(
        message,
        style: LullabayTypography.bodyMedium.copyWith(color: palette.charcoal),
      ),
    );
  }
}
