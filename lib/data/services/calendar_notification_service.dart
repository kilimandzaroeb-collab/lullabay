import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

import '../models/calendar_event.dart';

/// Lokalne, jednorazowe powiadomienia kalendarza dla Androida.
///
/// Treść nie zawiera nazwy wydarzenia, miejsca ani notatki. Powiadomienia są
/// planowane jako niedokładne alarmy, aby nie wymagać dostępu do dokładnych
/// alarmów Androida. Zgoda jest proszona wyłącznie po włączeniu przypomnienia.
class CalendarNotificationService {
  CalendarNotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const _payloadPrefix = 'lullabay-calendar:';
  static const _channelId = 'calendar_reminders';
  static const _channelName = 'Przypomnienia kalendarza';
  static const _channelDescription =
      'Neutralne przypomnienia o nadchodzących wydarzeniach.';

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

  /// Wywoływać wyłącznie w odpowiedzi na świadome włączenie przypomnienia.
  Future<bool> requestPermission() async {
    if (!_isAndroid) return false;
    await _ensureInitialized();
    final android = _androidPlugin;
    if (android == null) return false;

    if (await android.areNotificationsEnabled() == true) return true;
    final granted = await android.requestNotificationsPermission();
    return granted ?? false;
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
