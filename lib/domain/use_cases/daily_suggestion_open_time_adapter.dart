/// Converts explicitly opened daily-suggestion notifications into a local
/// wall-clock time. The input contains timestamps only; no card or profile data
/// is used.
class DailySuggestionOpenTimeAdapter {
  static const minimumOpenCount = 3;
  static const historyWindow = Duration(days: 30);
  static const defaultTimeMinutes = 10 * 60;
  static const minutesPerDay = 24 * 60;

  /// Keeps timestamps in the inclusive 30-day window and rejects future values.
  static List<DateTime> recentOpens(
    Iterable<DateTime> timestamps, {
    required DateTime now,
  }) {
    final cutoff = now.subtract(historyWindow);
    return timestamps
        .where(
          (timestamp) => !timestamp.isBefore(cutoff) && !timestamp.isAfter(now),
        )
        .toList()
      ..sort();
  }

  /// Returns the circular median local time, or null before three opens.
  ///
  /// The largest empty gap on the 24-hour clock is used as the cut point
  /// before taking the median. This keeps values around midnight together and
  /// is less sensitive to one unusually early or late open than an average.
  static int? typicalTimeMinutes(
    Iterable<DateTime> timestamps, {
    required DateTime now,
  }) {
    final recent = recentOpens(timestamps, now: now);
    if (recent.length < minimumOpenCount) return null;

    final minutes = recent.map((timestamp) {
      final local = timestamp.toLocal();
      return local.hour * 60 + local.minute;
    }).toList()..sort();

    var largestGap = -1;
    var startIndex = 0;
    for (var index = 0; index < minutes.length; index++) {
      final current = minutes[index];
      final next = index == minutes.length - 1
          ? minutes.first + minutesPerDay
          : minutes[index + 1];
      final gap = next - current;
      if (gap > largestGap) {
        largestGap = gap;
        startIndex = (index + 1) % minutes.length;
      }
    }

    final unwrapped = <int>[];
    var previous = -1;
    for (var offset = 0; offset < minutes.length; offset++) {
      var value = minutes[(startIndex + offset) % minutes.length];
      while (value < previous) {
        value += minutesPerDay;
      }
      unwrapped.add(value);
      previous = value;
    }

    final middle = unwrapped.length ~/ 2;
    final median = unwrapped.length.isOdd
        ? unwrapped[middle]
        : ((unwrapped[middle - 1] + unwrapped[middle]) / 2).round();
    return median % minutesPerDay;
  }
}
