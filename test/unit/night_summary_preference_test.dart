import 'package:test/test.dart';
import 'package:lullabay/core/settings/night_summary_preference.dart';

void main() {
  test(
    'defaults to disabled with all categories off and editable local times',
    () {
      const preference = NightSummaryPreference();

      expect(preference.enabled, isFalse);
      expect(preference.includeSleep, isFalse);
      expect(preference.includeFeeding, isFalse);
      expect(preference.includeDiaper, isFalse);
      expect(preference.hasAnyCategory, isFalse);
      expect(preference.startMinute, 20 * 60);
      expect(preference.endMinute, 8 * 60);
      expect(preference.isValid, isTrue);
    },
  );

  test('round-trips enabled categories and a custom time window', () {
    const preference = NightSummaryPreference(
      enabled: true,
      startMinute: 21 * 60 + 15,
      endMinute: 7 * 60 + 45,
      includeSleep: true,
      includeFeeding: false,
      includeDiaper: true,
    );

    expect(
      NightSummaryPreference.fromStorage(preference.toStorage()),
      preference,
    );
    expect(preference.hasAnyCategory, isTrue);
  });

  test(
    'resets malformed, unknown-version, and invalid time data to safe defaults',
    () {
      const defaults = NightSummaryPreference();
      expect(NightSummaryPreference.fromStorage('{bad'), defaults);
      expect(NightSummaryPreference.fromStorage('{"version":99}'), defaults);
      expect(
        NightSummaryPreference.fromStorage(
          '{"version":1,"enabled":true,"startMinute":120,"endMinute":120,'
          '"includeSleep":true,"includeFeeding":true,"includeDiaper":true}',
        ),
        defaults,
      );
    },
  );

  test('formats minutes without reading or storing a date', () {
    expect(formatNightSummaryMinute(0), '00:00');
    expect(formatNightSummaryMinute(20 * 60 + 5), '20:05');
    expect(formatNightSummaryMinute(24 * 60), '--:--');
  });
}
