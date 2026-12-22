import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

import '../models/calendar_event.dart';
import '../models/daily_suggestion_settings.dart';

/// Lokalne powiadomienia Androida: jednorazowe przypomnienia kalendarza
/// oraz opcjonalne, cykliczne powiadomienia o krótkiej karcie.
///
/// Przypomnienia wydarzeń nie powtarzają się i nie ujawniają ich szczegółów.
/// Oba rodzaje są niedokładne, prywatne i bez dźwięku/wibracji. Zgoda jest
/// proszona wyłącznie po świadomym włączeniu powiadomień w ustawieniach.
class CalendarNotificationService {
  CalendarNotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const _payloadPrefix = 'lullabay-calendar:';
  static const _channelId = 'calendar_reminders';
  static const _channelName = 'Przypomnienia kalendarza';
  static const _channelDescription =
      'Neutralne przypomnienia o nadchodzących wydarzeniach.';
  static const _suggestionChannelId = 'daily_suggestions';
  static const _suggestionChannelName = 'Krótkie podpowiedzi';
  static const _suggestionChannelDescription =
      'Dobrowolne, neutralne powiadomienia o nowej podpowiedzi.';
  static const _suggestionNotificationIds = [
    0x6C1001,
    0x6C1002,
    0x6C1003,
  ];

  static const _suggestionNotificationDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      _suggestionChannelId,
      _suggestionChannelName,
      channelDescription: _suggestionChannelDescription,
      importance: Importance.low,
      priority: Priority.low,
      playSound: false,
      enableVibration: false,
      visibility: NotificationVisibility.private,
    ),
  );

  static const _notificationDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.low,
      priority: Priority.low,
      playSound: false,
      enableVibration: false,
      visibility: NotificationVisibility.private,
    ),
  );

  final FlutterLocalNotificationsPlugin _plugin;
  Future<void>? _initialization;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<bool> notificationsEnabled() async {
    if (!_isAndroid) return false;
    await _ensureInitialized();
    final android = _androidPlugin;
    final enabled = await android?.areNotificationsEnabled();
    return enabled ?? false;
  }

  /// Wywoływać wyłącznie w odpowiedzi na świadome włączenie powiadomień.
  Future<bool> requestPermission() async {
    if (!_isAndroid) return false;
    await _ensureInitialized();
    final android = _androidPlugin;
    if (android == null) return false;

    if (await android.areNotificationsEnabled() == true) return true;
    final granted = await android.requestNotificationsPermission();
    return granted ?? false;
  }

  /// Planuje opcjonalne, neutralne powiadomienia o karcie „Dziś dla Was”.
  /// Ta metoda nigdy nie prosi o zgodę — zgodę pobieramy tylko z ustawień.
  Future<void> synchronizeDailySuggestionNotifications({
    required DailySuggestionFrequency frequency,
    required bool enabled,
    bool skipToday = false,
  }) async {
    if (!_isAndroid) return;
    await _ensureInitialized();
    await _refreshLocalTimezone();

    for (final id in _suggestionNotificationIds) {
      await _plugin.cancel(id: id);
    }
    if (!enabled ||
        frequency == DailySuggestionFrequency.importantRemindersOnly ||
        await notificationsEnabled() != true) {
      return;
    }

    if (frequency == DailySuggestionFrequency.daily) {
      await _scheduleRecurringSuggestionNotification(
        id: _suggestionNotificationIds.first,
        match: DateTimeComponents.time,
        skipToday: skipToday,
      );
      return;
    }

    const weekdays = [DateTime.monday, DateTime.wednesday, DateTime.friday];
    for (var index = 0; index < weekdays.length; index++) {
      await _scheduleRecurringSuggestionNotification(
        id: _suggestionNotificationIds[index],
        weekday: weekdays[index],
        match: DateTimeComponents.dayOfWeekAndTime,
        skipToday: skipToday,
      );
    }
  }

  Future<void> _scheduleRecurringSuggestionNotification({
    required int id,
    required DateTimeComponents match,
    int? weekday,
    bool skipToday = false,
  }) async {
    await _plugin.zonedSchedule(
      id: id,
      title: 'Lullabay',
      body: 'Pojawiła się nowa krótka podpowiedź dla Twojego etapu.',
      scheduledDate: _nextSuggestionTime(
        weekday: weekday,
        skipToday: skipToday,
      ),
      notificationDetails: _suggestionNotificationDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: match,
      payload: 'lullabay-daily-suggestion',
    );
  }

  timezone.TZDateTime _nextSuggestionTime({
    int? weekday,
    bool skipToday = false,
  }) {
    final location = timezone.local;
    return nextSuggestionTimeAt(
      location: location,
      now: timezone.TZDateTime.now(location),
      weekday: weekday,
      skipToday: skipToday,
    );
  }

  /// Calculates the first 10:00 local occurrence without adding fixed 24-hour
  /// durations. Calendar-date construction preserves wall-clock time over DST.
  @visibleForTesting
  static timezone.TZDateTime nextSuggestionTimeAt({
    required timezone.Location location,
    required timezone.TZDateTime now,
    int? weekday,
    bool skipToday = false,
  }) {
    timezone.TZDateTime atLocalTen(int dayOffset) => timezone.TZDateTime(
          location,
          now.year,
          now.month,
          now.day + dayOffset,
          10,
        );

    if (weekday == null) {
      final todayAtTen = atLocalTen(0);
      if (!skipToday && todayAtTen.isAfter(now)) return todayAtTen;
      return atLocalTen(1);
    }

    final dayOffset = (weekday - now.weekday + 7) % 7;
    final scheduled = atLocalTen(dayOffset);
    if ((skipToday && dayOffset == 0) || !scheduled.isAfter(now)) {
      return atLocalTen(dayOffset + 7);
    }
    return scheduled;
  }

  /// Synchronizuje lokalne alarmy z zapisanymi wydarzeniami przy starcie.
  /// Nie wyświetla prośby o uprawnienie — brak zgody nie blokuje kalendarza.
  Future<void> synchronize(List<CalendarEvent> events) async {
    if (!_isAndroid) return;
    await _ensureInitialized();
    await _refreshLocalTimezone();

    final now = DateTime.now();
    final desiredIds = <int>{
      for (final event in events)
        if (_hasFutureReminder(event, now)) notificationIdForEventId(event.id),
    };

    final pending = await _plugin.pendingNotificationRequests();
    for (final request in pending) {
      final isCalendarNotification =
          request.payload?.startsWith(_payloadPrefix) ?? false;
      if (isCalendarNotification && !desiredIds.contains(request.id)) {
        await _plugin.cancel(id: request.id);
      }
    }

    if (await notificationsEnabled() != true) return;
    for (final event in events) {
      await synchronizeEvent(event);
    }
  }

  /// Aktualizuje lub usuwa jedno przypomnienie po zmianie wydarzenia.
  Future<void> synchronizeEvent(CalendarEvent event) async {
    if (!_isAndroid) return;
    await _ensureInitialized();
    await _refreshLocalTimezone();

    final id = notificationIdForEventId(event.id);
    await _plugin.cancel(id: id);
    if (!_hasFutureReminder(event, DateTime.now())) return;
    if (await notificationsEnabled() != true) return;

    final reminderAt = event.startsAt.subtract(
      Duration(minutes: event.reminderMinutesBefore!),
    );
    await _plugin.zonedSchedule(
      id: id,
      title: 'Lullabay',
      body: 'Zbliża się zaplanowane wydarzenie.',
      scheduledDate: timezone.TZDateTime.from(reminderAt, timezone.local),
      notificationDetails: _notificationDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: '$_payloadPrefix${event.id}',
    );
  }

  Future<void> cancelEvent(String eventId) async {
    if (!_isAndroid) return;
    await _ensureInitialized();
    await _plugin.cancel(id: notificationIdForEventId(eventId));
  }

  AndroidFlutterLocalNotificationsPlugin? get _androidPlugin =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  Future<void> _ensureInitialized() {
    return _initialization ??= _initialize().catchError((Object error) {
      _initialization = null;
      throw error;
    });
  }

  Future<void> _refreshLocalTimezone() async {
    final deviceTimezone = await FlutterTimezone.getLocalTimezone();
    timezone.setLocalLocation(timezone.getLocation(deviceTimezone.identifier));
  }

  Future<void> _initialize() async {
    timezone_data.initializeTimeZones();
    await _refreshLocalTimezone();

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
  }

  static bool _hasFutureReminder(CalendarEvent event, DateTime now) {
    final reminderMinutes = event.reminderMinutesBefore;
    if (event.status != CalendarEventStatus.scheduled ||
        reminderMinutes == null) {
      return false;
    }
    final reminderAt = event.startsAt.subtract(Duration(minutes: reminderMinutes));
    return reminderAt.isAfter(now);
  }

  /// Stabilny identyfikator Androida (31-bit FNV-1a z ID wydarzenia).
  @visibleForTesting
  static int notificationIdForEventId(String eventId) {
    var hash = 0x811c9dc5;
    for (final codeUnit in eventId.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }
}
