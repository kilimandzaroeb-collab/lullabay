/// Rules that do not depend on Flutter plugins or the filesystem.
class C8VideoProjectPolicy {
  static const maximumClipDuration = Duration(seconds: 1);

  /// Stable local-calendar key captured when the recording starts.
  static String localDateKey(DateTime value) {
    final local = value.toLocal();
    final year = local.year.toString().padLeft(4, '0');
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  /// The age-one anniversary is calculated by local calendar date, not by 365
  /// elapsed days. A February 29 birth date normalizes to March 1 in a
  /// non-leap following year, matching Dart's local DateTime calendar rules.
  static DateTime? firstBirthdayDate(DateTime? birthDate) {
    if (birthDate == null) return null;
    final localBirthDate = birthDate.toLocal();
    return DateTime(
      localBirthDate.year + 1,
      localBirthDate.month,
      localBirthDate.day,
    );
  }

  static bool hasReachedFirstBirthday({
    required DateTime? birthDate,
    required DateTime now,
  }) {
    final firstBirthday = firstBirthdayDate(birthDate);
    if (firstBirthday == null) return false;
    final localNow = now.toLocal();
    final today = DateTime(localNow.year, localNow.month, localNow.day);
    return !today.isBefore(firstBirthday);
  }

  static bool isValidClipDuration(Duration duration) =>
      duration > Duration.zero && duration <= maximumClipDuration;
}
