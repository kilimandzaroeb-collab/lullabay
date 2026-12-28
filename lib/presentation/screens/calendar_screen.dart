import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/illustrations.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/calendar_providers.dart';
import 'package:lullabay/data/models/calendar_event.dart';
import 'package:lullabay/data/repositories/calendar_event_repository.dart';
import 'package:lullabay/data/services/calendar_ics_export_service.dart';
import 'package:lullabay/data/services/calendar_notification_service.dart';
import 'package:lullabay/presentation/widgets/calendar_corruption_notice.dart';
import 'package:lullabay/presentation/widgets/calendar_ics_export_dialog.dart';
import 'package:lullabay/presentation/widgets/page_header.dart';

/// Kalendarz offline: własne wydarzenia i lokalnie zapisane ustawienia przypomnień.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

enum _CalendarFilter { upcoming, completed, cancelled, all }
enum _CalendarViewMode { list, month }

class _CalendarScreenState extends ConsumerState<CalendarScreen>
    with WidgetsBindingObserver {
  _CalendarFilter _filter = _CalendarFilter.upcoming;
  _CalendarViewMode _viewMode = _CalendarViewMode.list;
  CalendarEventType? _typeFilter;
  bool _appWasBackgrounded = false;
  late DateTime _selectedDate;
  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _visibleMonth = DateTime(now.year, now.month, 1);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _appWasBackgrounded = true;
      return;
    }
    if (state == AppLifecycleState.resumed && _appWasBackgrounded) {
      _appWasBackgrounded = false;
      ref.invalidate(calendarEventsProvider);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final eventsAsync = ref.watch(calendarEventsProvider);

    return Scaffold(
      backgroundColor: context.lullabayColors.sand,
      body: SafeArea(
        child: eventsAsync.when(
          data: (snapshot) => _buildCalendar(context, snapshot),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _CalendarLoadError(
            onRetry: () => ref.invalidate(calendarEventsProvider),
          ),
        ),
      ),
    );
  }

  Widget _buildCalendar(
    BuildContext context,
    CalendarEventsSnapshot snapshot,
  ) {
    final events = snapshot.events;
    final isReadOnly = snapshot.hasCorruptData;
    final exportableEvents = CalendarIcsExportService.exportableEvents(events);
    final visibleEvents = _filteredEvents(events);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LullabayPageHeader(
            eyebrow: 'Planowanie na spokojnie',
            title: 'Kalendarz',
            subtitle:
                'Wizyty, badania i własne zadania — zapisane na tym urządzeniu.',
            illustration: LullabayIllustrations.stagePath,
            fallbackIcon: Icons.calendar_month_outlined,
          ),
          const SizedBox(height: 14),
          _ReminderInfoCard(),
          if (isReadOnly) ...[
            const SizedBox(height: 12),
            CalendarCorruptionNotice(
              documentUnreadable: snapshot.documentUnreadable,
              invalidRecordCount: snapshot.invalidRecordCount,
              onRepair: _repairCorruptData,
            ),
          ],
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: isReadOnly ? null : () => _editEvent(),
              icon: const Icon(Icons.add),
              label: const Text('Dodaj wydarzenie'),
              style: ElevatedButton.styleFrom(
                backgroundColor: context.lullabayColors.clay,
                foregroundColor: context.lullabayColors.cream,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Builder(
            builder: (shareButtonContext) => SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: isReadOnly || exportableEvents.isEmpty
                    ? null
                    : () => _exportEventsToIcs(
                          exportableEvents,
                          sharePositionOrigin:
                              _sharePositionOrigin(shareButtonContext),
                        ),
                icon: const Icon(Icons.ios_share_outlined),
                label: const Text('Eksportuj wybrane do kalendarza'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  foregroundColor: context.lullabayColors.clay,
                ),
              ),
            ),
          ),
          if (isReadOnly)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Najpierw napraw lokalny kalendarz, aby wyeksportować kompletne dane.',
                style: LullabayTypography.labelSmall.copyWith(
                  color: context.lullabayColors.mutedText,
                ),
              ),
            )
          else if (exportableEvents.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Brak aktywnych wydarzeń do eksportu.',
                style: LullabayTypography.labelSmall.copyWith(
                  color: context.lullabayColors.mutedText,
                ),
              ),
            ),
          const SizedBox(height: 24),
          Text(
            'Twoje wydarzenia',
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 21,
              color: context.lullabayColors.leaf,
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
                  selectedColor: context.lullabayColors.mint,
                  backgroundColor: context.lullabayColors.cream,
                  labelStyle: LullabayTypography.labelSmall.copyWith(
                    color: context.lullabayColors.charcoal,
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
              color: context.lullabayColors.mutedText,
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
                selectedColor: context.lullabayColors.mint,
                backgroundColor: context.lullabayColors.cream,
              ),
              ChoiceChip(
                label: const Text('Własne'),
                selected: _typeFilter == CalendarEventType.personal,
                onSelected: (_) => setState(
                  () => _typeFilter = CalendarEventType.personal,
                ),
                selectedColor: context.lullabayColors.mint,
                backgroundColor: context.lullabayColors.cream,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Sugestie terminów nie są jeszcze dostępne; możesz dodawać własne wydarzenia.',
            style: LullabayTypography.labelSmall.copyWith(
              color: context.lullabayColors.mutedText,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Widok',
            style: LullabayTypography.labelSmall.copyWith(
              color: context.lullabayColors.mutedText,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Lista'),
                selected: _viewMode == _CalendarViewMode.list,
                onSelected: (_) => setState(
                  () => _viewMode = _CalendarViewMode.list,
                ),
                selectedColor: context.lullabayColors.mint,
                backgroundColor: context.lullabayColors.cream,
              ),
              ChoiceChip(
                label: const Text('Miesiąc'),
                selected: _viewMode == _CalendarViewMode.month,
                onSelected: (_) => setState(
                  () => _viewMode = _CalendarViewMode.month,
                ),
                selectedColor: context.lullabayColors.mint,
                backgroundColor: context.lullabayColors.cream,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_viewMode == _CalendarViewMode.list)
            _buildEventList(visibleEvents, isReadOnly: isReadOnly)
          else
            _buildMonthView(visibleEvents, isReadOnly: isReadOnly),
        ],
      ),
    );
  }

  Widget _buildEventList(
    List<CalendarEvent> events, {
    required bool isReadOnly,
  }) {
    if (events.isEmpty) {
      return _EmptyCalendarState(
        filter: _filter,
        onAdd: isReadOnly ? null : () => _editEvent(),
      );
    }
    return Column(
      children: [
        for (final event in events)
          _calendarEventCard(event, isReadOnly: isReadOnly),
      ],
    );
  }

  Widget _buildMonthView(
    List<CalendarEvent> events, {
    required bool isReadOnly,
  }) {
    final selectedEvents = events
        .where((event) => _isSameCalendarDay(event.startsAt, _selectedDate))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _CalendarMonthGrid(
          month: _visibleMonth,
          selectedDate: _selectedDate,
          events: events,
          onSelectDate: (date) => setState(() => _selectedDate = date),
          onMonthChanged: _changeMonth,
          onToday: _selectToday,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                'Wydarzenia — ${_formatDate(_selectedDate)}',
                style: LullabayTypography.bodyMedium.copyWith(
                  color: context.lullabayColors.charcoal,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: isReadOnly
                  ? null
                  : () => _editEvent(initialDate: _selectedDate),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Dodaj'),
            ),
          ],
        ),
        if (selectedEvents.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'Brak wydarzeń w tym dniu. Możesz dodać własne, jeśli chcesz.',
              style: LullabayTypography.labelSmall.copyWith(
                color: context.lullabayColors.mutedText,
                height: 1.45,
              ),
            ),
          )
        else
          for (final event in selectedEvents)
            _calendarEventCard(event, isReadOnly: isReadOnly),
      ],
    );
  }

  Widget _calendarEventCard(
    CalendarEvent event, {
    required bool isReadOnly,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _CalendarEventCard(
        event: event,
        readOnly: isReadOnly,
        onEdit: () => _editEvent(initialEvent: event),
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
    );
  }

  void _changeMonth(int offset) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + offset);
      _selectedDate = _visibleMonth;
    });
  }

  void _selectToday() {
    final today = DateTime.now();
    setState(() {
      _selectedDate = DateTime(today.year, today.month, today.day);
      _visibleMonth = DateTime(today.year, today.month, 1);
    });
  }

  static bool _isSameCalendarDay(DateTime left, DateTime right) =>
      left.year == right.year &&
      left.month == right.month &&
      left.day == right.day;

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

  void _showMutationFailure(Object error, String fallbackMessage) {
    if (!mounted) return;
    final message = error is CalendarDataCorruptionException
        ? 'Napraw uszkodzone dane kalendarza przed wprowadzaniem zmian.'
        : fallbackMessage;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _repairCorruptData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Naprawić lokalny kalendarz?'),
        content: const Text(
          'Zachowamy wydarzenia, które dało się odczytać, i zapiszemy kopię '
          'poprzedniego pliku w pamięci aplikacji. Uszkodzonych wpisów nie '
          'można odtworzyć z tej kopii automatycznie.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Anuluj'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Zachowaj wydarzenia i napraw kalendarz'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await ref.read(calendarEventsProvider.notifier).repairCorruptData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Naprawiono kalendarz; kopia poprzedniego zapisu została zachowana.'),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nie udało się naprawić kalendarza.')),
      );
    }
  }

  Rect? _sharePositionOrigin(BuildContext context) {
    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return null;
    return renderObject.localToGlobal(Offset.zero) & renderObject.size;
  }

  Future<void> _exportEventsToIcs(
    List<CalendarEvent> events, {
    required Rect? sharePositionOrigin,
  }) async {
    final selectedEvents = await showDialog<List<CalendarEvent>>(
      context: context,
      builder: (_) => CalendarIcsExportDialog(events: events),
    );
    if (selectedEvents == null || selectedEvents.isEmpty || !mounted) return;

    try {
      final result = await ref
          .read(calendarIcsShareServiceProvider)
          .shareEvents(
            selectedEvents,
            sharePositionOrigin: sharePositionOrigin,
          );
      if (!mounted) return;
      if (result == ShareResultStatus.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Plik ICS przekazano do udostępniania. Zatwierdź import w wybranym kalendarzu.',
            ),
          ),
        );
      } else if (result == ShareResultStatus.unavailable) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Nie można potwierdzić importu pliku. Sprawdź jego status w wybranej aplikacji.',
            ),
          ),
        );
      }
    } on UnimplementedError {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Ta platforma nie obsługuje udostępniania plików kalendarza.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Nie udało się przygotować pliku ICS. Wydarzenia pozostały w kalendarzu aplikacji.',
          ),
        ),
      );
    }
  }

  Future<void> _editEvent({
    CalendarEvent? initialEvent,
    DateTime? initialDate,
  }) async {
    final event = await showDialog<CalendarEvent>(
      context: context,
      builder: (_) => _EventEditorDialog(
        initialEvent: initialEvent,
        initialDate: initialDate,
        notificationService: ref.read(calendarNotificationServiceProvider),
      ),
    );
    if (event == null || !mounted) return;

    try {
      await ref.read(calendarEventsProvider.notifier).upsert(event);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wydarzenie zapisano na tym urządzeniu.')),
      );
    } catch (error) {
      _showMutationFailure(error, 'Nie udało się zapisać wydarzenia.');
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
    } catch (error) {
      _showMutationFailure(error, 'Nie udało się zmienić wydarzenia.');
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
            child: Text(
              'Usuń',
              style: TextStyle(color: Theme.of(dialogContext).colorScheme.error),
            ),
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
    } catch (error) {
      _showMutationFailure(error, 'Nie udało się usunąć wydarzenia.');
    }
  }
}

class _CalendarMonthGrid extends StatelessWidget {
  final DateTime month;
  final DateTime selectedDate;
  final List<CalendarEvent> events;
  final ValueChanged<DateTime> onSelectDate;
  final ValueChanged<int> onMonthChanged;
  final VoidCallback onToday;

  const _CalendarMonthGrid({
    required this.month,
    required this.selectedDate,
    required this.events,
    required this.onSelectDate,
    required this.onMonthChanged,
    required this.onToday,
  });

  @override
  Widget build(BuildContext context) {
    final firstWeekdayOffset = DateTime(month.year, month.month, 1).weekday - 1;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final cellCount = ((firstWeekdayOffset + daysInMonth + 6) ~/ 7) * 7;
    final eventsByDay = <int, List<CalendarEvent>>{};
    for (final event in events) {
      if (event.startsAt.year == month.year &&
          event.startsAt.month == month.month) {
        eventsByDay.putIfAbsent(event.startsAt.day, () => []).add(event);
      }
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.lullabayColors.sage.withOpacity(0.55)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Poprzedni miesiąc',
                onPressed: () => onMonthChanged(-1),
                icon: const Icon(Icons.chevron_left),
                color: context.lullabayColors.clay,
              ),
              Expanded(
                child: Text(
                  '${_monthName(month.month)} ${month.year}',
                  textAlign: TextAlign.center,
                  style: LullabayTypography.bodyMedium.copyWith(
                    color: context.lullabayColors.charcoal,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Następny miesiąc',
                onPressed: () => onMonthChanged(1),
                icon: const Icon(Icons.chevron_right),
                color: context.lullabayColors.clay,
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onToday,
              child: const Text('Dzisiaj'),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (final weekday in const ['Pon', 'Wt', 'Śr', 'Czw', 'Pt', 'Sob', 'Nd'])
                Expanded(
                  child: Center(
                    child: Text(
                      weekday,
                      style: LullabayTypography.labelSmall.copyWith(
                        color: context.lullabayColors.mutedText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            primary: false,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: cellCount,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 4,
              mainAxisSpacing: 4,
              childAspectRatio: 0.8,
            ),
            itemBuilder: (context, index) {
              final dayNumber = index - firstWeekdayOffset + 1;
              if (dayNumber < 1 || dayNumber > daysInMonth) {
                return const SizedBox.shrink();
              }

              final date = DateTime(month.year, month.month, dayNumber);
              final dayEvents = eventsByDay[dayNumber] ?? const <CalendarEvent>[];
              final hasPersonal = dayEvents.any(
                (event) => event.type == CalendarEventType.personal,
              );
              final hasSuggested = dayEvents.any(
                (event) => event.type == CalendarEventType.suggested,
              );
              final isSelected = _sameDate(date, selectedDate);
              final today = DateTime.now();
              final isToday = _sameDate(date, today);

              return Semantics(
                button: true,
                selected: isSelected,
                onTap: () => onSelectDate(date),
                excludeSemantics: true,
                label: '${dayNumber} ${_monthNameGenitive(month.month)} '
                    '${month.year}, ${dayEvents.length} wydarzeń',
                child: InkWell(
                  onTap: () => onSelectDate(date),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? context.lullabayColors.sage.withOpacity(0.65)
                          : context.lullabayColors.sand,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isToday
                            ? context.lullabayColors.clay
                            : Colors.transparent,
                        width: isToday ? 1.4 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$dayNumber',
                          style: LullabayTypography.labelSmall.copyWith(
                            color: context.lullabayColors.charcoal,
                            fontWeight: isSelected || isToday
                                ? FontWeight.w700
                                : FontWeight.normal,
                          ),
                        ),
                        if (hasPersonal || hasSuggested) ...[
                          const SizedBox(height: 3),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (hasPersonal)
                                _CalendarEventDot(
                                  color: context.lullabayColors.clay,
                                ),
                              if (hasPersonal && hasSuggested)
                                const SizedBox(width: 3),
                              if (hasSuggested)
                                _CalendarEventDot(
                                  color: context.lullabayColors.leaf,
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _CalendarMonthLegend(
                color: context.lullabayColors.clay,
                label: 'Własne',
              ),
              if (events.any(
                (event) => event.type == CalendarEventType.suggested,
              ))
                _CalendarMonthLegend(
                  color: context.lullabayColors.leaf,
                  label: 'Sugestie',
                ),
            ],
          ),
        ],
      ),
    );
  }

  static bool _sameDate(DateTime left, DateTime right) =>
      left.year == right.year &&
      left.month == right.month &&
      left.day == right.day;
}

class _CalendarEventDot extends StatelessWidget {
  final Color color;

  const _CalendarEventDot({required this.color});

  @override
  Widget build(BuildContext context) => Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}

class _CalendarMonthLegend extends StatelessWidget {
  final Color color;
  final String label;

  const _CalendarMonthLegend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _CalendarEventDot(color: color),
        const SizedBox(width: 6),
        Text(
          label,
          style: LullabayTypography.labelSmall.copyWith(
            color: context.lullabayColors.mutedText,
          ),
        ),
      ],
    );
  }
}

class _CalendarEventCard extends StatelessWidget {
  final CalendarEvent event;
  final bool readOnly;
  final VoidCallback onEdit;
  final VoidCallback onComplete;
  final VoidCallback onCancel;
  final VoidCallback onRestore;
  final VoidCallback onDelete;

  const _CalendarEventCard({
    required this.event,
    required this.readOnly,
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
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.lullabayColors.sage.withOpacity(0.45)),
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
                    color: context.lullabayColors.charcoal,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Opcje wydarzenia',
                enabled: !readOnly,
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
                      child: Text('Edytuj lub przełóż'),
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
              text: 'Ustawienie przypomnienia: ${event.reminderLabel}',
              color: context.lullabayColors.leaf,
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
  final Color? color;

  const _EventDetail({
    required this.icon,
    required this.text,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final detailColor = color ?? context.lullabayColors.charcoal;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: detailColor.withOpacity(0.72)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: LullabayTypography.labelSmall.copyWith(
              color: detailColor.withOpacity(0.8),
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
        color: context.lullabayColors.sand,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: context.lullabayColors.clay),
          const SizedBox(width: 5),
          Text(
            label,
            style: LullabayTypography.labelSmall.copyWith(
              color: context.lullabayColors.charcoal,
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
        color: context.lullabayColors.sage.withOpacity(0.28),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.notifications_none,
            size: 20,
            color: context.lullabayColors.leaf,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Przypomnienie jest lokalne. Jeśli urządzenie wymaga zgody, '
              'zapytamy o nią dopiero przy włączeniu przypomnienia. Treść '
              'powiadomienia nie ujawnia nazwy, miejsca ani notatki wydarzenia. '
              'Czas dostarczenia może zależeć od ustawień Androida.',
              style: LullabayTypography.labelSmall.copyWith(
                color: context.lullabayColors.mutedText,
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
  final VoidCallback? onAdd;

  const _EmptyCalendarState({required this.filter, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final isUpcoming = filter == _CalendarFilter.upcoming;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(
            Icons.event_note,
            size: 38,
            color: context.lullabayColors.clay,
          ),
          const SizedBox(height: 12),
          Text(
            isUpcoming ? 'Nie masz nadchodzących wydarzeń' : 'Brak wydarzeń',
            textAlign: TextAlign.center,
            style: LullabayTypography.bodyMedium.copyWith(
              color: context.lullabayColors.charcoal,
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
              color: context.lullabayColors.mutedText,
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
            Icon(Icons.error_outline, color: context.lullabayColors.clay, size: 36),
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
  final DateTime? initialDate;
  final CalendarNotificationService notificationService;

  const _EventEditorDialog({
    this.initialEvent,
    this.initialDate,
    required this.notificationService,
  });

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
  bool? _notificationsAllowed;
  String? _titleError;

  static const _reminderChoices = [5, 15, 30, 60, 1440];

  @override
  void initState() {
    super.initState();
    final event = widget.initialEvent;
    _titleController = TextEditingController(text: event?.title ?? '');
    _locationController = TextEditingController(text: event?.location ?? '');
    _noteController = TextEditingController(text: event?.note ?? '');
    _startsAt = event?.startsAt ?? _defaultDateTime(widget.initialDate);
    _reminderEnabled = event?.reminderMinutesBefore != null;
    _reminderMinutes = event?.reminderMinutesBefore ?? 15;
    unawaited(_loadNotificationPermission());
  }

  static DateTime _defaultDateTime(DateTime? date) {
    final now = DateTime.now();
    final baseDate = date ?? now;
    final sameDay = baseDate.year == now.year &&
        baseDate.month == now.month &&
        baseDate.day == now.day;
    final hour = date == null || sameDay ? now.hour + 1 : 9;
    return DateTime(baseDate.year, baseDate.month, baseDate.day, hour);
  }

  Future<void> _loadNotificationPermission() async {
    try {
      final allowed = await widget.notificationService.notificationsEnabled();
      if (mounted) setState(() => _notificationsAllowed = allowed);
    } catch (_) {
      if (mounted) setState(() => _notificationsAllowed = false);
    }
  }

  Future<void> _onReminderChanged(bool enabled) async {
    if (!enabled) {
      setState(() => _reminderEnabled = false);
      return;
    }

    var allowed = false;
    try {
      allowed = await widget.notificationService.requestPermission();
    } catch (_) {
      // Błąd integracji nie blokuje zapisu wydarzenia ani preferencji.
    }
    if (!mounted) return;

    setState(() {
      _reminderEnabled = true;
      _notificationsAllowed = allowed;
    });
    if (!allowed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Ustawienie przypomnienia zapisze się, ale Android nie wyśle '
            'powiadomienia bez zgody.',
          ),
        ),
      );
    }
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
                onChanged: (value) => _onReminderChanged(value),
                title: const Text('Ustaw przypomnienie'),
                subtitle: Text(
                  _notificationsAllowed == false
                      ? 'Ustawienie zapisze się, ale system nie wyśle '
                          'powiadomienia bez zgody.'
                      : _notificationsAllowed == true
                          ? 'Jedno lokalne, ciche powiadomienie będzie neutralne '
                              'i nie pokaże szczegółów wydarzenia.'
                          : 'Przy włączeniu poprosimy o zgodę, jeśli urządzenie '
                              'jej wymaga.',
                ),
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
                  'Android wyśle jedno ciche, neutralne powiadomienie, jeśli '
                  'zgoda jest aktywna. Nie pokaże nazwy, miejsca ani notatki wydarzenia; '
                  'jeśli wyprzedzenie już minęło, powiadomienie nie będzie '
                  'planowane. Android może dostarczyć je z opóźnieniem.',
                  style: LullabayTypography.labelSmall.copyWith(
                    color: context.lullabayColors.mutedText,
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
            backgroundColor: context.lullabayColors.clay,
            foregroundColor: context.lullabayColors.cream,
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

String _monthName(int month) => const [
      'styczeń',
      'luty',
      'marzec',
      'kwiecień',
      'maj',
      'czerwiec',
      'lipiec',
      'sierpień',
      'wrzesień',
      'październik',
      'listopad',
      'grudzień',
    ][month - 1];

String _monthNameGenitive(int month) => const [
      'stycznia',
      'lutego',
      'marca',
      'kwietnia',
      'maja',
      'czerwca',
      'lipca',
      'sierpnia',
      'września',
      'października',
      'listopada',
      'grudnia',
    ][month - 1];
