import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/domain/use_cases/pregnancy_calculator.dart';

void main() {
  group('PregnancyCalculator.fromDueDate', () {
    test('oblicza tydzień i dzień z daty porodu', () {
      final now = DateTime(2026, 12, 14);
      final due = DateTime(2027, 3, 14); // 90 dni od "dziś"
      final info = PregnancyCalculator.fromDueDate(due, now: now);

      expect(info.daysUntilDue, 90);
      // 280 - 90 = 190 dni ciąży → 27. tydzień, dzień 2 (dzień 1 w obrębie tygodnia)
      expect(info.week, 27);
      expect(info.day, 1);
      expect(info.overdue, isFalse);
      expect(info.weekDayLabel, '27. tydzień, dzień 2');
    });

    test('termin dziś = 40. tydzień, dzień 1', () {
      final now = DateTime(2026, 12, 14);
      final info = PregnancyCalculator.fromDueDate(now, now: now);

      expect(info.daysUntilDue, 0);
      expect(info.week, 40);
      expect(info.day, 0);
    });

    test('po terminie: overdue = true, tydzień powyżej 40', () {
      final now = DateTime(2026, 12, 14);
      final due = DateTime(2026, 12, 7); // 7 dni temu
      final info = PregnancyCalculator.fromDueDate(due, now: now);

      expect(info.daysUntilDue, -7);
      expect(info.overdue, isTrue);
      expect(info.week, 41);
    });

    test('ignoruje godziny — liczy tylko daty', () {
      final now = DateTime(2026, 12, 14, 23, 59);
      final due = DateTime(2027, 3, 14, 0, 1);
      final info = PregnancyCalculator.fromDueDate(due, now: now);

      expect(info.daysUntilDue, 90);
    });
  });

  group('PregnancyCalculator.fromBirthDate', () {
    test('oblicza wiek dziecka', () {
      final now = DateTime(2026, 12, 14);
      final born = DateTime(2026, 11, 14); // 30 dni temu
      final age = PregnancyCalculator.fromBirthDate(born, now: now);

      expect(age.days, 30);
      expect(age.weeks, 4);
      expect(age.months, 1);
      expect(age.label, '1. miesiąc');
    });

    test('noworodek: etykieta w dniach', () {
      final now = DateTime(2026, 12, 14);
      final born = DateTime(2026, 12, 12);
      final age = PregnancyCalculator.fromBirthDate(born, now: now);

      expect(age.days, 2);
      expect(age.label, '2. dzień');
    });
  });
}
