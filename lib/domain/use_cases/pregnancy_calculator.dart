/// Logika obliczania etapu ciąży / wieku dziecka na podstawie dat.
///
/// Czysta logika Dart (bez Flutter) — łatwa do testowania jednostkowego.
/// Ciąża pełna trwa 280 dni (40 tygodni), liczonych od pierwszego dnia
/// ostatniej miesiączki (LMP) — standard położniczy.

/// Informacja o aktualnym etapie ciąży.
class PregnancyInfo {
  /// Pełne tygodnie ciąży (np. 27).
  final int week;

  /// Dzień w obrębie tygodnia, 0–6 (0 = pierwszy dzień tygodnia).
  final int day;

  /// Ile dni pozostało do przewidywanego terminu porodu (ujemne = po terminie).
  final int daysUntilDue;

  /// Przewidywany termin porodu (EDD).
  final DateTime dueDate;

  /// Czy termin już minął.
  final bool overdue;

  const PregnancyInfo({
    required this.week,
    required this.day,
    required this.daysUntilDue,
    required this.dueDate,
    required this.overdue,
  });

  /// Np. "27. tydzień, dzień 2" (dzień liczony od 1, jak w kalendarzu ciąży).
  String get weekDayLabel => '$week. tydzień, dzień ${day + 1}';
}

/// Informacja o wieku dziecka po porodzie.
class BabyAgeInfo {
  /// Wiek w dniach.
  final int days;

  /// Wiek w pełnych tygodniach.
  final int weeks;

  /// Wiek w pełnych miesiącach (przybliżenie: 30 dni).
  final int months;

  const BabyAgeInfo({
    required this.days,
    required this.weeks,
    required this.months,
  });

  /// Krótka etykieta: "3. miesiąc" / "5. tydzień" / "12. dzień".
  String get label {
    if (months >= 1) return '$months. miesiąc';
    if (weeks >= 1) return '$weeks. tydzień';
    return '$days. dzień';
  }
}

class PregnancyCalculator {
  /// Pełna ciąża: 40 tygodni = 280 dni.
  static const int fullTermDays = 280;

  /// Oblicza etap ciąży na podstawie przewidywanego terminu porodu.
  ///
  /// [now] służy do testów — domyślnie dzisiejsza data.
  static PregnancyInfo fromDueDate(DateTime dueDate, {DateTime? now}) {
    final today = _dateOnly(now ?? DateTime.now());
    final due = _dateOnly(dueDate);
    final daysUntilDue = due.difference(today).inDays;
    final daysPregnant = fullTermDays - daysUntilDue;
    final week = daysPregnant < 0 ? 0 : daysPregnant ~/ 7;
    final day = daysPregnant < 0 ? 0 : daysPregnant % 7;
    return PregnancyInfo(
      week: week,
      day: day,
      daysUntilDue: daysUntilDue,
      dueDate: due,
      overdue: daysUntilDue < 0,
    );
  }

  /// Oblicza wiek dziecka na podstawie daty urodzenia.
  static BabyAgeInfo fromBirthDate(DateTime birthDate, {DateTime? now}) {
    final today = _dateOnly(now ?? DateTime.now());
    final born = _dateOnly(birthDate);
    final days = today.difference(born).inDays;
    final safeDays = days < 0 ? 0 : days;
    return BabyAgeInfo(
      days: safeDays,
      weeks: safeDays ~/ 7,
      months: safeDays ~/ 30,
    );
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
}
