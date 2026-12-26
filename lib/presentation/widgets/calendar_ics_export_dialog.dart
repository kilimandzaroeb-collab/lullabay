import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:lullabay/data/models/calendar_event.dart';
import 'package:lullabay/data/services/calendar_ics_export_service.dart';

/// Lets the user choose entries and inspect their privacy-safe ICS preview.
/// Returns the confirmed selection; cancelling returns null.
class CalendarIcsExportDialog extends StatefulWidget {
  final List<CalendarEvent> events;

  const CalendarIcsExportDialog({super.key, required this.events});

  @override
  State<CalendarIcsExportDialog> createState() =>
      _CalendarIcsExportDialogState();
}

class _CalendarIcsExportDialogState extends State<CalendarIcsExportDialog> {
  late final List<CalendarEvent> _events =
      CalendarIcsExportService.exportableEvents(widget.events);
  final Set<String> _selectedIds = {};
  bool _showPreview = false;

  List<CalendarEvent> get _selectedEvents =>
      CalendarIcsExportService.exportableEvents(
        _events.where((event) => _selectedIds.contains(event.id)),
      );

  @override
  Widget build(BuildContext context) {
    final selectedEvents = _selectedEvents;
    final dialogHeight = math.min(
      460.0,
      MediaQuery.sizeOf(context).height * 0.54,
    );

    return AlertDialog(
      title: Text(_showPreview ? 'Podgląd pliku ICS' : 'Eksport do kalendarza'),
      content: SizedBox(
        width: 460,
        height: dialogHeight,
        child: _showPreview ? _buildPreview(selectedEvents) : _buildSelection(),
      ),
      actions: _showPreview
          ? [
              TextButton(
                onPressed: () => setState(() => _showPreview = false),
                child: const Text('Wróć'),
              ),
              ElevatedButton.icon(
                onPressed: () => Navigator.of(context).pop(selectedEvents),
                icon: const Icon(Icons.ios_share_outlined),
                label: const Text('Udostępnij plik ICS'),
              ),
            ]
          : [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Anuluj'),
              ),
              ElevatedButton(
                onPressed: selectedEvents.isEmpty
                    ? null
                    : () => setState(() => _showPreview = true),
                child: Text('Podgląd ICS (${selectedEvents.length})'),
              ),
            ],
    );
  }

  Widget _buildSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Wybierz zaplanowane wydarzenia, które chcesz wyeksportować. '
          'Zakończone i anulowane wpisy są pomijane.',
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            itemCount: _events.length,
            itemBuilder: (context, index) {
              final event = _events[index];
              return CheckboxListTile(
                key: ValueKey('ics-export-${event.id}'),
                value: _selectedIds.contains(event.id),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  event.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(_formatDateTime(event.startsAt)),
                onChanged: (checked) {
                  setState(() {
                    if (checked == true) {
                      _selectedIds.add(event.id);
                    } else {
                      _selectedIds.remove(event.id);
                    }
                  });
                },
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        const _ExportPrivacyNote(
          text:
              'Podgląd pokaże dokładnie eksportowane pola. Wpisana nazwa, '
              'miejsce, notatka i lokalne przypomnienie pozostają poza plikiem.',
        ),
      ],
    );
  }

  Widget _buildPreview(List<CalendarEvent> selectedEvents) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Do pliku trafi ${selectedEvents.length == 1 ? 'to wydarzenie' : 'te wydarzenia'}:',
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            itemCount: selectedEvents.length,
            itemBuilder: (context, index) {
              final event = selectedEvents[index];
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_outlined),
                title: const Text(CalendarIcsExportService.exportedSummary),
                subtitle: Text(_formatDateTime(event.startsAt)),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        const _ExportPrivacyNote(
          text:
              'Plik zawiera neutralny tytuł i moment rozpoczęcia (UTC), bez '
              'wpisanej nazwy, miejsca, notatki, przypomnienia ani alarmu. '
              'Kalendarz docelowy wyświetli czas w swojej strefie i może dodać '
              'własne domyślne przypomnienie — sprawdź je przed importem. Czas '
              'trwania nie jest zapisany w aplikacji.',
        ),
        const SizedBox(height: 8),
        const Text(
          'Następny krok otworzy systemowe udostępnianie. Sam wybierzesz '
          'aplikację lub miejsce zapisu; nie każda aplikacja przyjmuje ICS '
          'bezpośrednio, a czasem import wymaga komputera. Eksport nie dodaje '
          'wydarzeń po cichu.',
        ),
      ],
    );
  }
}

class _ExportPrivacyNote extends StatelessWidget {
  final String text;

  const _ExportPrivacyNote({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text, style: Theme.of(context).textTheme.bodySmall),
    );
  }
}

String _formatDateTime(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}.'
    '${value.month.toString().padLeft(2, '0')}.'
    '${value.year}  '
    '${value.hour.toString().padLeft(2, '0')}:'
    '${value.minute.toString().padLeft(2, '0')}';
