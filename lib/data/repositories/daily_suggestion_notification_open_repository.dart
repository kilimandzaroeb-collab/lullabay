import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/use_cases/daily_suggestion_open_time_adapter.dart';

/// Local history for the optional daily-suggestion notification adaptation.
/// The preference contains only epoch-millisecond timestamps, never card IDs,
/// titles, profile details, delivery events, or dismissals.
class DailySuggestionNotificationOpenRepository {
  static const storageKey = 'lullabay.daily_suggestion_opened_at.v1';

  final Future<SharedPreferences> Function() _preferencesLoader;
  Future<void> _operationQueue = Future<void>.value();

  DailySuggestionNotificationOpenRepository({
    Future<SharedPreferences> Function()? preferencesLoader,
  }) : _preferencesLoader = preferencesLoader ?? SharedPreferences.getInstance;

  /// Loads and prunes the local timestamps to the rolling 30-day window.
  Future<List<DateTime>> loadRecentOpenTimestamps({DateTime? now}) {
    final referenceTime = now ?? DateTime.now();
    return _enqueue(() => _loadRecentOpenTimestamps(referenceTime));
  }

  /// Adds one timestamp for an explicit notification selection, then prunes.
  Future<List<DateTime>> recordOpen({DateTime? openedAt}) {
    final timestamp = (openedAt ?? DateTime.now()).toLocal();
    return _enqueue(() async {
      final recent = await _loadRecentOpenTimestamps(timestamp);
      recent.add(timestamp);
      recent.sort();
      await _saveTimestamps(recent);
      return recent;
    });
  }

  /// Deletes only the timestamps used by B13.
  Future<void> clear() {
    return _enqueue(() async {
      final preferences = await _preferencesLoader();
      if (!preferences.containsKey(storageKey)) return;
      final removed = await preferences.remove(storageKey);
      if (!removed && preferences.containsKey(storageKey)) {
        throw StateError('Nie udało się wyzerować lokalnej historii otwarć.');
      }
    });
  }

  Future<List<DateTime>> _loadRecentOpenTimestamps(DateTime now) async {
    final preferences = await _preferencesLoader();
    final raw = preferences.getStringList(storageKey) ?? const <String>[];
    final parsed = <DateTime>[];
    for (final value in raw) {
      final milliseconds = int.tryParse(value);
      if (milliseconds == null) continue;
      parsed.add(DateTime.fromMillisecondsSinceEpoch(milliseconds));
    }

    final recent = DailySuggestionOpenTimeAdapter.recentOpens(parsed, now: now);
    final serialized = recent
        .map((timestamp) => timestamp.millisecondsSinceEpoch.toString())
        .toList(growable: false);
    if (!_sameValues(raw, serialized)) {
      await _saveStringList(preferences, serialized);
    }
    return recent;
  }

  Future<void> _saveTimestamps(List<DateTime> timestamps) async {
    final preferences = await _preferencesLoader();
    final serialized = timestamps
        .map((timestamp) => timestamp.millisecondsSinceEpoch.toString())
        .toList(growable: false);
    await _saveStringList(preferences, serialized);
  }

  Future<void> _saveStringList(
    SharedPreferences preferences,
    List<String> timestamps,
  ) async {
    final saved = await preferences.setStringList(storageKey, timestamps);
    if (!saved) {
      throw StateError('Nie udało się zapisać lokalnej historii otwarć.');
    }
  }

  bool _sameValues(List<String> first, List<String> second) {
    if (first.length != second.length) return false;
    for (var index = 0; index < first.length; index++) {
      if (first[index] != second[index]) return false;
    }
    return true;
  }

  Future<T> _enqueue<T>(Future<T> Function() operation) {
    final completer = Completer<T>();
    final next = _operationQueue.then((_) async {
      try {
        completer.complete(await operation());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    _operationQueue = next.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    return completer.future;
  }
}
