import 'package:test/test.dart';
import 'package:lullabay/domain/use_cases/daily_suggestion_open_time_adapter.dart';

void main() {
  group('DailySuggestionOpenTimeAdapter', () {
    final now = DateTime(2026, 12, 12, 12);

    test('wymaga trzech jawnych otwarć w ostatnich 30 dniach', () {
      final timestamps = [
        DateTime(2026, 12, 10, 9),
        DateTime(2026, 12, 11, 9, 10),
      ];

      expect(
        DailySuggestionOpenTimeAdapter.typicalTimeMinutes(timestamps, now: now),
        isNull,
      );
      expect(
        DailySuggestionOpenTimeAdapter.typicalTimeMinutes([
          ...timestamps,
          DateTime(2026, 12, 12, 8, 50),
        ], now: now),
        9 * 60,
      );
    });

    test('używa kołowej mediany dla otwarć po obu stronach północy', () {
      final timestamps = [
        DateTime(2026, 12, 10, 23, 55),
        DateTime(2026, 12, 11, 0, 5),
        DateTime(2026, 12, 12, 0, 15),
      ];

      expect(
        DailySuggestionOpenTimeAdapter.typicalTimeMinutes(timestamps, now: now),
        5,
      );
    });

    test(
      'włącznie przyjmuje granicę 30 dni, odrzuca starsze i przyszłe daty',
      () {
        final cutoff = now.subtract(
          DailySuggestionOpenTimeAdapter.historyWindow,
        );
        final timestamps = [
          cutoff,
          cutoff.add(const Duration(minutes: 1)),
          cutoff.subtract(const Duration(milliseconds: 1)),
          now.add(const Duration(milliseconds: 1)),
        ];

        expect(
          DailySuggestionOpenTimeAdapter.recentOpens(timestamps, now: now),
          [cutoff, cutoff.add(const Duration(minutes: 1))],
        );
      },
    );

    test(
      'odporna mediana nie przesuwa się do pojedynczego późnego otwarcia',
      () {
        final timestamps = [
          DateTime(2026, 12, 10, 8, 55),
          DateTime(2026, 12, 11, 9),
          DateTime(2026, 12, 11, 23),
        ];

        expect(
          DailySuggestionOpenTimeAdapter.typicalTimeMinutes(
            timestamps,
            now: now,
          ),
          8 * 60 + 55,
        );
      },
    );
  });
}
