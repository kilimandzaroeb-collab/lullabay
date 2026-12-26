import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/care_entry_provider.dart';
import 'package:lullabay/core/utils/health_timeline_pdf_export.dart';
import 'package:lullabay/data/models/care_entry.dart';
import 'package:lullabay/domain/use_cases/health_timeline.dart';
import 'package:lullabay/presentation/screens/care_log_screen.dart';
import 'package:lullabay/presentation/widgets/route_back_button.dart';

class HealthTimelineScreen extends ConsumerStatefulWidget {
  const HealthTimelineScreen({super.key});

  @override
  ConsumerState<HealthTimelineScreen> createState() =>
      _HealthTimelineScreenState();
}

class _HealthTimelineScreenState extends ConsumerState<HealthTimelineScreen> {
  final Set<String> _selectedIds = <String>{};
  bool _preparingPdf = false;

  List<CareEntry> _b8Entries(List<CareEntry> entries) =>
      HealthTimelineSelection.timeline(entries);

  Future<void> _addEntry() async {
    final type = await showModalBottomSheet<CareEntryType>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
              child: Text(
                'Co chcesz dodać do osi czasu?',
                style: LullabayTypography.displayLarge.copyWith(fontSize: 20),
              ),
            ),
            for (final item in const [
              CareEntryType.exam,
              CareEntryType.healthVisit,
              CareEntryType.symptom,
              CareEntryType.medication,
            ])
              ListTile(
                leading: Icon(_timelineIcon(item)),
                title: Text(item.label),
                onTap: () => Navigator.of(sheetContext).pop(item),
              ),
          ],
        ),
      ),
    );
    if (type == null || !mounted) return;
    await _editEntry(type: type);
  }

  Future<void> _editEntry({CareEntry? entry, CareEntryType? type}) async {
    final selectedType = entry?.type ?? type;
    if (selectedType == null) return;
    final result = await showDialog<CareEntry>(
      context: context,
      builder: (dialogContext) =>
          CareEntryEditorDialog(type: selectedType, initialEntry: entry),
    );
    if (result == null || !mounted) return;
    try {
      await ref.read(careEntriesProvider.notifier).upsert(result);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nie udało się zapisać wpisu.')),
      );
    }
  }

  Future<void> _deleteEntry(CareEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Usunąć ten wpis?'),
        content: const Text(
          'Wpis zostanie usunięty z lokalnego Dziennika i z osi czasu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Anuluj'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Usuń',
              style: TextStyle(
                color: Theme.of(dialogContext).colorScheme.error,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(careEntriesProvider.notifier).delete(entry.id);
      if (mounted) setState(() => _selectedIds.remove(entry.id));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nie udało się usunąć wpisu.')),
      );
    }
  }

  void _toggleAll(List<CareEntry> entries) {
    final ids = entries.map((entry) => entry.id).toSet();
    final allSelected = ids.isNotEmpty && ids.every(_selectedIds.contains);
    setState(() {
      if (allSelected) {
        _selectedIds.removeAll(ids);
      } else {
        _selectedIds.addAll(ids);
      }
    });
  }

  Future<void> _previewAndExport(List<CareEntry> allEntries) async {
    if (_preparingPdf) return;
    final selected = HealthTimelineSelection.forExport(
      allEntries,
      _selectedIds,
    );
    if (selected.isEmpty) return;

    setState(() => _preparingPdf = true);
    try {
      final pdfBytes = await buildHealthTimelinePdfBytes(selected);
      final pageImages = <Uint8List>[];
      await for (final page in Printing.raster(pdfBytes, dpi: 72)) {
        pageImages.add(await page.toPng());
      }
      if (!mounted) return;
      if (pageImages.isEmpty) {
        throw StateError('PDF podglądu nie zawiera stron.');
      }

      var reviewed = false;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            final previewHeight =
                (MediaQuery.of(dialogContext).size.height * 0.55)
                    .clamp(280.0, 520.0)
                    .toDouble();
            return AlertDialog(
              title: Text('Pełny podgląd PDF · ${pageImages.length} stron'),
              content: SizedBox(
                width: 520,
                height: previewHeight,
                child: Column(
                  children: [
                    Text(
                      'Przejrzyj wszystkie strony. Dokument zawiera wyłącznie wpisy zaznaczone wcześniej (${selected.length}).',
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
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x18000000),
                                      blurRadius: 5,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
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
                        'Przejrzałem cały PDF i chcę udostępnić tylko zaznaczone wpisy.',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Wróć'),
                ),
                FilledButton.icon(
                  onPressed: reviewed
                      ? () => Navigator.of(dialogContext).pop(true)
                      : null,
                  icon: const Icon(Icons.ios_share_outlined),
                  label: const Text('Udostępnij PDF'),
                ),
              ],
            );
          },
        ),
      );
      if (confirmed != true || !mounted) return;
      await shareHealthTimelinePdf(pdfBytes);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nie udało się przygotować lub udostępnić PDF.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _preparingPdf = false);
    }
  }

  Widget _buildTimeline(List<CareEntry> allEntries) {
    final entries = _b8Entries(allEntries);
    final ids = entries.map((entry) => entry.id).toSet();
    final selectedCount = ids.where(_selectedIds.contains).length;
    final allSelected = ids.isNotEmpty && ids.every(_selectedIds.contains);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
            children: [
              _localStorageNotice(),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Badania, wizyty, objawy i leki',
                      style: LullabayTypography.displayLarge.copyWith(
                        fontSize: 20,
                        color: context.lullabayColors.leaf,
                      ),
                    ),
                  ),
                  if (entries.isNotEmpty)
                    TextButton(
                      onPressed: () => _toggleAll(entries),
                      child: Text(
                        allSelected ? 'Odznacz wszystko' : 'Zaznacz wszystko',
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Wybierz tylko te pozycje, które chcesz pokazać. Wpisy pochodzą z lokalnego Dziennika.',
                style: LullabayTypography.labelSmall.copyWith(
                  color: context.lullabayColors.mutedText,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              if (entries.isEmpty)
                _emptyState()
              else
                for (final entry in entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _TimelineEntryCard(
                      entry: entry,
                      selected: _selectedIds.contains(entry.id),
                      onSelectionChanged: (selected) {
                        setState(() {
                          if (selected) {
                            _selectedIds.add(entry.id);
                          } else {
                            _selectedIds.remove(entry.id);
                          }
                        });
                      },
                      onEdit: () => _editEntry(entry: entry),
                      onDelete: () => _deleteEntry(entry),
                    ),
                  ),
            ],
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          decoration: BoxDecoration(
            color: context.lullabayColors.sand,
            border: Border(
              top: BorderSide(color: context.lullabayColors.border),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                selectedCount == 0
                    ? 'Nic nie jest zaznaczone. Eksport nie obejmie wpisów automatycznie.'
                    : 'Zaznaczono ${_entryCountLabel(selectedCount)} — przed eksportem pokażę podgląd.',
                style: LullabayTypography.labelSmall.copyWith(
                  color: context.lullabayColors.mutedText,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: selectedCount == 0 || _preparingPdf
                      ? null
                      : () => _previewAndExport(allEntries),
                  icon: _preparingPdf
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(
                    _preparingPdf
                        ? 'Przygotowuję pełny podgląd…'
                        : 'Podgląd i PDF ($selectedCount)',
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _localStorageNotice() {
    final palette = context.lullabayColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: palette.butter.withOpacity(0.55),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline_rounded, color: palette.charcoal),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Lokalne wpisy zdrowotne',
                  style: LullabayTypography.bodyMedium.copyWith(
                    color: palette.charcoal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            'Oś korzysta z istniejącego Dziennika i nie synchronizuje danych z chmurą. Obecny lokalny magazyn nie szyfruje treści osobno w spoczynku. Zaznaczone informacje trafią do PDF dopiero po podglądzie i potwierdzeniu.',
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.charcoal,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    final palette = context.lullabayColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.sage.withOpacity(0.4)),
      ),
      child: Column(
        children: [
          Icon(Icons.timeline_rounded, size: 30, color: palette.leaf),
          const SizedBox(height: 8),
          Text(
            'Oś czasu jest pusta',
            style: LullabayTypography.bodyMedium.copyWith(
              color: palette.charcoal,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Dodaj własny wpis. Aplikacja nie dopisuje terminów ani danych z innych części bez Twojego działania.',
            textAlign: TextAlign.center,
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entriesAsync = ref.watch(careEntriesProvider);
    return Scaffold(
      backgroundColor: context.lullabayColors.sand,
      appBar: AppBar(
        leading: const RouteBackButton(fallbackLocation: '/opieka'),
        title: const Text('Oś czasu dla lekarza'),
        backgroundColor: context.lullabayColors.sand,
        foregroundColor: context.lullabayColors.charcoal,
      ),
      body: entriesAsync.when(
        data: _buildTimeline,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Nie udało się wczytać lokalnego Dziennika.'),
              TextButton(
                onPressed: () => ref.invalidate(careEntriesProvider),
                child: const Text('Spróbuj ponownie'),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addEntry,
        icon: const Icon(Icons.add),
        label: const Text('Dodaj wpis'),
      ),
    );
  }
}

class _TimelineEntryCard extends StatelessWidget {
  final CareEntry entry;
  final bool selected;
  final ValueChanged<bool> onSelectionChanged;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TimelineEntryCard({
    required this.entry,
    required this.selected,
    required this.onSelectionChanged,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(8, 9, 8, 12),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: selected ? palette.primary : palette.sage.withOpacity(0.4),
          width: selected ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Checkbox(
                value: selected,
                onChanged: (value) => onSelectionChanged(value ?? false),
              ),
              Icon(_timelineIcon(entry.type), color: palette.leaf),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.type.label,
                      style: LullabayTypography.bodyMedium.copyWith(
                        color: palette.charcoal,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      _formatDateTime(entry.startedAt),
                      style: LullabayTypography.labelSmall.copyWith(
                        color: palette.leaf,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Opcje wpisu',
                onSelected: (value) {
                  if (value == 'edit') onEdit();
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edytuj')),
                  PopupMenuItem(value: 'delete', child: Text('Usuń')),
                ],
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 52, right: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title ?? 'Bez tytułu',
                  style: LullabayTypography.bodyMedium.copyWith(
                    color: palette.charcoal,
                  ),
                ),
                if (entry.source != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Źródło: ${entry.source}',
                    style: LullabayTypography.labelSmall.copyWith(
                      color: palette.mutedText,
                    ),
                  ),
                ],
                if (entry.note != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    entry.note!,
                    style: LullabayTypography.labelSmall.copyWith(
                      color: palette.mutedText,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

IconData _timelineIcon(CareEntryType type) => switch (type) {
  CareEntryType.healthVisit => Icons.medical_information_outlined,
  CareEntryType.exam => Icons.science_outlined,
  CareEntryType.symptom => Icons.healing_outlined,
  CareEntryType.medication => Icons.local_pharmacy_outlined,
  _ => Icons.event_note_outlined,
};

String _entryCountLabel(int count) {
  if (count == 1) return '1 wpis';
  final lastTwoDigits = count % 100;
  final lastDigit = count % 10;
  if ((lastTwoDigits < 12 || lastTwoDigits > 14) &&
      lastDigit >= 2 &&
      lastDigit <= 4) {
    return '$count wpisy';
  }
  return '$count wpisów';
}

String _formatDateTime(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}.${value.month.toString().padLeft(2, '0')}.${value.year} '
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
