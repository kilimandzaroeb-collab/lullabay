import 'package:test/test.dart';

import 'package:lullabay/core/settings/night_feeding_preference.dart';

void main() {
  group('NightFeedingPreference', () {
    const defaultPreference = NightFeedingPreference();

    test('domyślnie harmonogram jest wyłączony i ustawiony na 23:00–06:00', () {
      expect(defaultPreference.scheduleEnabled, isFalse);
      expect(defaultPreference.startMinute, 23 * 60);
      expect(defaultPreference.endMinute, 6 * 60);
      expect(
        defaultPreference.isScheduledActiveAt(DateTime(2026, 12, 12, 23)),
        isFalse,
      );
    });

    test(
      'zakres nocny przechodzi przez północ; początek włączny, koniec wyłączny',
      () {
        const preference = NightFeedingPreference(scheduleEnabled: true);

        expect(
          preference.isScheduledActiveAt(DateTime(2026, 12, 12, 22, 59)),
          isFalse,
        );
        expect(
          preference.isScheduledActiveAt(DateTime(2026, 12, 12, 23)),
          isTrue,
        );
        expect(
          preference.isScheduledActiveAt(DateTime(2026, 12, 13, 5, 59)),
          isTrue,
        );
        expect(
          preference.isScheduledActiveAt(DateTime(2026, 12, 13, 6)),
          isFalse,
        );
      },
    );

    test('obsługuje harmonogram, który nie przechodzi przez północ', () {
      const preference = NightFeedingPreference(
        scheduleEnabled: true,
        startMinute: 20 * 60,
        endMinute: 22 * 60,
      );

      expect(
        preference.isScheduledActiveAt(DateTime(2026, 12, 12, 19, 59)),
        isFalse,
      );
      expect(
        preference.isScheduledActiveAt(DateTime(2026, 12, 12, 20)),
        isTrue,
      );
      expect(
        preference.isScheduledActiveAt(DateTime(2026, 12, 12, 21, 59)),
        isTrue,
      );
      expect(
        preference.isScheduledActiveAt(DateTime(2026, 12, 12, 22)),
        isFalse,
      );
    });

    test('ręczne nadpisanie ma pierwszeństwo przed harmonogramem', () {
      const preference = NightFeedingPreference(scheduleEnabled: true);
      final daytime = DateTime(2026, 12, 12, 12);
      final night = DateTime(2026, 12, 12, 23, 30);

      expect(
        const NightFeedingModeState(preference: preference).isActiveAt(daytime),
        isFalse,
      );
      expect(
        const NightFeedingModeState(
          preference: preference,
          manualOverride: NightFeedingManualOverride.forceOn,
        ).isActiveAt(daytime),
        isTrue,
      );
      expect(
        const NightFeedingModeState(
          preference: preference,
          manualOverride: NightFeedingManualOverride.forceOff,
        ).isActiveAt(night),
        isFalse,
      );
    });

    test('ustawienia można bezpiecznie serializować lokalnie', () {
      const preference = NightFeedingPreference(
        scheduleEnabled: true,
        startMinute: 22 * 60 + 15,
        endMinute: 7 * 60 + 45,
      );

      expect(
        NightFeedingPreference.fromStorage(preference.toStorage()),
        preference,
      );
      expect(NightFeedingPreference.fromStorage(null), defaultPreference);
      expect(NightFeedingPreference.fromStorage('{broken'), defaultPreference);
      expect(
        NightFeedingPreference.fromStorage(
          '{"version":1,"scheduleEnabled":true,"startMinute":10,"endMinute":10}',
        ),
        defaultPreference,
      );
    });

    test('formatowanie czasu ma stałe dwucyfrowe pola', () {
      expect(formatLocalMinute(0), '00:00');
      expect(formatLocalMinute(6 * 60 + 5), '06:05');
      expect(formatLocalMinute(23 * 60 + 59), '23:59');
      expect(formatLocalMinute(-1), '--:--');
    });

    test(
      'uwzględnia lokalny zegar podczas wiosennej zmiany czasu w Warszawie',
      () {
        final beforeJump = DateTime.utc(2026, 3, 29, 0, 59);
        final afterJump = DateTime.utc(2026, 3, 29, 1);
        final atEnd = DateTime.utc(2026, 3, 29, 4);
        final localBefore = beforeJump.toLocal();
        final localAfter = afterJump.toLocal();
        final localEnd = atEnd.toLocal();

        if (localBefore.hour != 1 ||
            localAfter.hour != 3 ||
            localEnd.hour != 6) {
          markTestSkipped(
            'Uruchom z TZ=Europe/Warsaw, aby sprawdzić zmianę czasu DST.',
          );
        }

        const preference = NightFeedingPreference(scheduleEnabled: true);
        expect(preference.isScheduledActiveAt(beforeJump), isTrue);
        expect(preference.isScheduledActiveAt(afterJump), isTrue);
        expect(preference.isScheduledActiveAt(atEnd), isFalse);
      },
    );

    test(
      'uwzględnia powtórzoną godzinę podczas jesiennej zmiany czasu w Warszawie',
      () {
        final firstTwoThirty = DateTime.utc(2026, 10, 25, 0, 30);
        final repeatedTwoThirty = DateTime.utc(2026, 10, 25, 1, 30);
        final atEnd = DateTime.utc(2026, 10, 25, 5);
        final firstLocal = firstTwoThirty.toLocal();
        final repeatedLocal = repeatedTwoThirty.toLocal();
        final localEnd = atEnd.toLocal();

        if (firstLocal.hour != 2 ||
            repeatedLocal.hour != 2 ||
            localEnd.hour != 6) {
          markTestSkipped(
            'Uruchom z TZ=Europe/Warsaw, aby sprawdzić zmianę czasu DST.',
          );
        }

        const preference = NightFeedingPreference(scheduleEnabled: true);
        expect(preference.isScheduledActiveAt(firstTwoThirty), isTrue);
        expect(preference.isScheduledActiveAt(repeatedTwoThirty), isTrue);
        expect(preference.isScheduledActiveAt(atEnd), isFalse);
      },
    );
  });
}
