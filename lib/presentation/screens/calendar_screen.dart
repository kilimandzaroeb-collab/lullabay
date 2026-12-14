import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/calendar_providers.dart';
import 'package:lullabay/data/models/calendar_event.dart';

/// Kalendarz offline: własne wydarzenia i lokalnie zapisane ustawienia przypomnień.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

enum _CalendarFilter { upcoming, completed, cancelled, all }

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  _CalendarFilter _filter = _CalendarFilter.upcoming;
  CalendarEventType? _typeFilter;

  @override
  Widget build(BuildContext context) {
    final eventsAsync = ref.watch(calendarEventsProvider);

    return Scaffold(
      backgroundColor: LullabayColors.sand,
      body: SafeArea(
        child: eventsAsync.when(
          data: (events) => _buildCalendar(context, events),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _CalendarLoadError(
            onRetry: () => ref.invalidate(calendarEventsProvider),
          ),
        ),
      ),
    );
  }

  Widget _buildCalendar(BuildContext context, List<CalendarEvent> events) {
    final visibleEvents = _filteredEvents(events);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kalendarz',
            style: LullabayTypography.displayLarge.copyWith(
              color: LullabayColors.clay,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Wizyty, badania i własne zadania — zapisane na tym urządzeniu.',
            style: LullabayTypography.bodyMedium.copyWith(
              color: LullabayColors.charcoal.withOpacity(0.72),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          _ReminderInfoCard(),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _editEvent(),
              icon: const Icon(Icons.add),
              label: const Text('Dodaj wydarzenie'),
              style: ElevatedButton.styleFrom(
                backgroundColor: LullabayColors.clay,
                foregroundColor: LullabayColors.cream,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Twoje wydarzenia',
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 21,
              color: LullabayColors.leaf,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final filter in _CalendarFilter.values)
                ChoiceChip(
                  label: Text(_filterLabel(filter)),
                  selected: _filter == filter,
                  onSelected: (_) => setState(() => _filter = filter),
                  selectedColor: LullabayColors.sage,
                  backgroundColor: LullabayColors.cream,
                  labelStyle: LullabayTypography.labelSmall.copyWith(
                    color: LullabayColors.charcoal,
                    fontWeight: _filter == filter
                        ? FontWeight.w600
                        : FontWeight.normal,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Rodzaj',
            style: LullabayTypography.labelSmall.copyWith(
              color: LullabayColors.charcoal.withOpacity(0.7),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Wszystkie'),
                selected: _typeFilter == null,
                onSelected: (_) => setState(() => _typeFilter = null),
                selectedColor: LullabayColors.sage,
                backgroundColor: LullabayColors.cream,
              ),
              ChoiceChip(
                label: const Text('Własne'),
                selected: _typeFilter == CalendarEventType.personal,
                onSelected: (_) => setState(
                  () => _typeFilter = CalendarEventType.personal,
                ),
                selectedColor: LullabayColors.sage,
                backgroundColor: LullabayColors.cream,
              ),
              ChoiceChip(
                label: const Text('Sugestie'),
                selected: _typeFilter == CalendarEventType.suggested,
                onSelected: (_) => setState(
                  () => _typeFilter = CalendarEventType.suggested,
                ),
                selectedColor: LullabayColors.sage,
                backgroundColor: LullabayColors.cream,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (visibleEvents.isEmpty)
            _EmptyCalendarState(
              filter: _filter,
              onAdd: () => _editEvent(),
            )
          else
            for (final event in visibleEvents)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _CalendarEventCard(
                  event: event,
                  onEdit: () => _editEvent(event),
                  onComplete: () => _setEventStatus(
                    event,
                    CalendarEventStatus.completed,
                  ),
                  onCancel: () => _setEventStatus(
                    event,
                    CalendarEventStatus.cancelled,
                  ),
                  onRestore: () => _setEventStatus(
                    event,
                    CalendarEventStatus.scheduled,
                  ),
                  onDelete: () => _deleteEvent(event),
                ),
              ),
        ],
      ),
    );
  }

  List<CalendarEvent> _filteredEvents(List<CalendarEvent> events) {
    final now = DateTime.now();
    final filtered = events.where((event) {
      if (_typeFilter != null && event.type != _typeFilter) return false;
      switch (_filter) {
        case _CalendarFilter.upcoming:
          return event.status == CalendarEventStatus.scheduled &&
              !event.startsAt.isBefore(now);
        case _CalendarFilter.completed:
          return event.status == CalendarEventStatus.completed;
        case _CalendarFilter.cancelled:
          return event.status == CalendarEventStatus.cancelled;
        case _CalendarFilter.all:
          return true;
      }
    }).toList();
    filtered.sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return filtered;
  }

  String _filterLabel(_CalendarFilter filter) {
    switch (filter) {
      case _CalendarFilter.upcoming:
        return 'Nadchodzące';
      case _CalendarFilter.completed:
        return 'Zakończone';
      case _CalendarFilter.cancelled:
        return 'Anulowane';
      case _CalendarFilter.all:
        return 'Wszystkie';
    }
  }

  Future<void> _editEvent([CalendarEvent? initialEvent]) async {
    final event = await showDialog<CalendarEvent>(
      context: context,
      builder: (_) => _EventEditorDialog(initialEvent: initialEvent),
    );
    if (event == null || !mounted) return;

    try {
      await ref.read(calendarEventsProvider.notifier).upsert(event);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wydarzenie zapisano na tym urządzeniu.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nie udało się zapisać wydarzenia.')),
      );
    }
  }

  Future<void> _setEventStatus(
    CalendarEvent event,
    CalendarEventStatus status,
  ) async {
    try {
      await ref
          .read(calendarEventsProvider.notifier)
          .updateStatus(event.id, status);
      if (!mounted) return;
      final message = switch (status) {
        CalendarEventStatus.completed => 'Oznaczono wydarzenie jako zakończone.',
        CalendarEventStatus.cancelled => 'Wydarzenie anulowano.',
        CalendarEventStatus.scheduled => 'Przywrócono wydarzenie.',
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nie udało się zmienić wydarzenia.')),
      );
    }
  }

  Future<void> _deleteEvent(CalendarEvent event) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Usunąć wydarzenie?'),
        content: Text('„${event.title}” zostanie usunięte z tego urządzenia.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Anuluj'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Usuń', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await ref.read(calendarEventsProvider.notifier).delete(event.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wydarzenie usunięto.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nie udało się usunąć wydarzenia.')),
      );
    }
  }
}

class _CalendarEventCard extends StatelessWidget {
  final CalendarEvent event;
  final VoidCallback onEdit;
  final VoidCallback onComplete;
  final VoidCallback onCancel;
  final VoidCallback onRestore;
  final VoidCallback onDelete;

  const _CalendarEventCard({
    required this.event,
    required this.onEdit,
    required this.onComplete,
    required this.onCancel,
    required this.onRestore,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: LullabayColors.cream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: LullabayColors.sage.withOpacity(0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  event.title,
                  style: LullabayTypography.bodyMedium.copyWith(
                    color: LullabayColors.charcoal,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Opcje wydarzenia',
                onSelected: (value) {
                  switch (value) {
                    case 'edit':
                      onEdit();
                      break;
                    case 'complete':
                      onComplete();
                      break;
                    case 'cancel':
                      onCancel();
                      break;
                    case 'restore':
                      onRestore();
                      break;
                    case 'delete':
                      onDelete();
                      break;
                  }
                },
                itemBuilder: (context) => [
                  if (event.status == CalendarEventStatus.scheduled) ...[
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Edytuj / przełóż'),
                    ),
                    const PopupMenuItem(
                      value: 'complete',
                      child: Text('Oznacz jako zakończone'),
                    ),
                    const PopupMenuItem(
                      value: 'cancel',
                      child: Text('Anuluj wydarzenie'),
                    ),
                  ] else
                    const PopupMenuItem(
                      value: 'restore',
                      child: Text('Przywróć jako nadchodzące'),
                    ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Usuń'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _EventTag(
                icon: Icons.calendar_today_outlined,
                label: _formatDate(event.startsAt),
              ),
              _EventTag(
                icon: Icons.schedule_outlined,
                label: _formatTime(event.startsAt),
              ),
              _EventTag(
                icon: Icons.person_outline,
                label: event.type == CalendarEventType.personal
                    ? 'Własne'
                    : 'Sugestia Lullabay',
              ),
              if (event.status != CalendarEventStatus.scheduled)
                _EventTag(
                  icon: event.status == CalendarEventStatus.completed
                      ? Icons.check_circle_outline
                      : Icons.event_busy,
                  label: event.status == CalendarEventStatus.completed
                      ? 'Zakończone'
                      : 'Anulowane',
                ),
            ],
          ),
          if (event.location != null && event.location!.isNotEmpty) ...[
            const SizedBox(height: 10),
            _EventDetail(
              icon: Icons.place_outlined,
              text: event.location!,
            ),
          ],
          if (event.note != null && event.note!.isNotEmpty) ...[
            const SizedBox(height: 8),
            _EventDetail(
              icon: Icons.notes,
              text: event.note!,
            ),
          ],
          if (event.reminderLabel != null) ...[
            const SizedBox(height: 10),
            _EventDetail(
              icon: Icons.notifications_none,
              text: 'Przypomnienie zapisane: ${event.reminderLabel}',
              color: LullabayColors.leaf,
            ),
          ],
        ],
      ),
    );
  }
}

class _EventDetail extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _EventDetail({
    required this.icon,
    required this.text,
    this.color = LullabayColors.charcoal,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: color.withOpacity(0.72)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: LullabayTypography.labelSmall.copyWith(
              color: color.withOpacity(0.8),
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

class _EventTag extends StatelessWidget {
  final IconData icon;
  final String label;

  const _EventTag({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: LullabayColors.sand,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: LullabayColors.clay),
          const SizedBox(width: 5),
          Text(
            label,
            style: LullabayTypography.labelSmall.copyWith(
              color: LullabayColors.charcoal,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReminderInfoCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: LullabayColors.sage.withOpacity(0.28),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.notifications_none,
            size: 20,
            color: LullabayColors.leaf,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Ustawienia przypomnienia zapisują się razem z wydarzeniem. '
              'Powiadomienia systemowe dodamy w osobnym kroku.',
              style: LullabayTypography.labelSmall.copyWith(
                color: LullabayColors.charcoal.withOpacity(0.76),
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyCalendarState extends StatelessWidget {
  final _CalendarFilter filter;
  final VoidCallback onAdd;

  const _EmptyCalendarState({required this.filter, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final isUpcoming = filter == _CalendarFilter.upcoming;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: LullabayColors.cream,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.event_note,
            size: 38,
            color: LullabayColors.clay,
          ),
          const SizedBox(height: 12),
          Text(
            isUpcoming ? 'Nie masz nadchodzących wydarzeń' : 'Brak wydarzeń',
            textAlign: TextAlign.center,
            style: LullabayTypography.bodyMedium.copyWith(
              color: LullabayColors.charcoal,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isUpcoming
                ? 'Dodaj wizytę, badanie lub własne przypomnienie. '
                    'Możesz je później edytować albo oznaczyć jako zakończone.'
                : 'W tej kategorii nie ma jeszcze wydarzeń.',
            textAlign: TextAlign.center,
            style: LullabayTypography.labelSmall.copyWith(
              color: LullabayColors.charcoal.withOpacity(0.68),
              height: 1.45,
            ),
          ),
          if (isUpcoming) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Dodaj pierwsze wydarzenie'),
            ),
          ],
        ],
      ),
    );
  }
}

class _CalendarLoadError extends StatelessWidget {
  final VoidCallback onRetry;

  const _CalendarLoadError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: LullabayColors.clay, size: 36),
            const SizedBox(height: 12),
            const Text('Nie udało się wczytać kalendarza.'),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onRetry,
              child: const Text('Spróbuj ponownie'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventEditorDialog extends StatefulWidget {
  final CalendarEvent? initialEvent;

  const _EventEditorDialog({this.initialEvent});

  @override
  State<_EventEditorDialog> createState() => _EventEditorDialogState();
}

class _EventEditorDialogState extends State<_EventEditorDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _locationController;
  late final TextEditingController _noteController;
  late DateTime _startsAt;
  late bool _reminderEnabled;
  late int _reminderMinutes;
  String? _titleError;

  static const _reminderChoices = [5, 15, 30, 60, 1440];

  @override
  void initState() {
    super.initState();
    final event = widget.initialEvent;
    _titleController = TextEditingController(text: event?.title ?? '');
    _locationController = TextEditingController(text: event?.location ?? '');
    _noteController = TextEditingController(text: event?.note ?? '');
    _startsAt = event?.startsAt ?? _defaultDateTime();
    _reminderEnabled = event?.reminderMinutesBefore != null;
    _reminderMinutes = event?.reminderMinutesBefore ?? 15;
  }

  static DateTime _defaultDateTime() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, now.hour + 1);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _startsAt,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _startsAt = DateTime(
        selected.year,
        selected.month,
        selected.day,
        _startsAt.hour,
        _startsAt.minute,
      );
    });
  }

  Future<void> _chooseTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_startsAt),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _startsAt = DateTime(
        _startsAt.year,
        _startsAt.month,
        _startsAt.day,
        selected.hour,
        selected.minute,
      );
    });
  }

  void _save() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = 'Wpisz nazwę wydarzenia.');
      return;
    }

    final existing = widget.initialEvent;
    final event = CalendarEvent(
      id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: title,
      startsAt: _startsAt,
      location: _emptyToNull(_locationController.text),
      note: _emptyToNull(_noteController.text),
      reminderMinutesBefore: _reminderEnabled ? _reminderMinutes : null,
      type: existing?.type ?? CalendarEventType.personal,
      status: CalendarEventStatus.scheduled,
    );
    Navigator.of(context).pop(event);
  }

  String? _emptyToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.initialEvent;
    return AlertDialog(
      title: Text(existing == null ? 'Dodaj wydarzenie' : 'Edytuj wydarzenie'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _titleController,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 80,
                decoration: InputDecoration(
                  labelText: 'Nazwa wydarzenia',
                  hintText: 'Np. wizyta lub własne zadanie',
                  errorText: _titleError,
                ),
                onChanged: (_) {
                  if (_titleError != null) setState(() => _titleError = null);
                },
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _chooseDate,
                      icon: const Icon(Icons.calendar_today_outlined),
                      label: Text(_formatDate(_startsAt)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _chooseTime,
                      icon: const Icon(Icons.schedule_outlined),
                      label: Text(_formatTime(_startsAt)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _locationController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Miejsce (opcjonalnie)',
                  prefixIcon: Icon(Icons.place_outlined),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _noteController,
                textCapitalization: TextCapitalization.sentences,
                minLines: 2,
                maxLines: 4,
                maxLength: 240,
                decoration: const InputDecoration(
                  labelText: 'Notatka (opcjonalnie)',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _reminderEnabled,
                onChanged: (value) =>
                    setState(() => _reminderEnabled = value),
                title: const Text('Ustaw przypomnienie'),
                subtitle: const Text('Zapisze się razem z wydarzeniem.'),
              ),
              if (_reminderEnabled)
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Wyprzedzenie przypomnienia',
                    border: OutlineInputBorder(),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: _reminderMinutes,
                      isExpanded: true,
                      items: [
                        for (final minutes in _reminderChoices)
                          DropdownMenuItem(
                            value: minutes,
                            child: Text(_reminderOptionLabel(minutes)),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _reminderMinutes = value);
                        }
                      },
                    ),
                  ),
                ),
              if (_reminderEnabled) ...[
                const SizedBox(height: 6),
                Text(
                  'W tej wersji przypomnienie jest zapisywane w kalendarzu; '
                  'nie wysyła jeszcze powiadomienia systemowego.',
                  style: LullabayTypography.labelSmall.copyWith(
                    color: LullabayColors.charcoal.withOpacity(0.62),
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Anuluj'),
        ),
        ElevatedButton(
          onPressed: _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: LullabayColors.clay,
            foregroundColor: LullabayColors.cream,
          ),
          child: const Text('Zapisz'),
        ),
      ],
    );
  }
}

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';

String _formatTime(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

String _reminderOptionLabel(int minutes) {
  switch (minutes) {
    case 5:
      return '5 minut przed';
    case 15:
      return '15 minut przed';
    case 30:
      return '30 minut przed';
    case 60:
      return '1 godzinę przed';
    case 1440:
      return '1 dzień przed';
    default:
      return '$minutes minut przed';
  }
}
