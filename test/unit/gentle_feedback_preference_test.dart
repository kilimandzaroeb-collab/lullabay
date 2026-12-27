import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lullabay/core/settings/gentle_feedback_preference.dart';
import 'package:lullabay/data/repositories/gentle_feedback_preference_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('potwierdzenia są domyślnie wyłączone', () async {
    final repository = GentleFeedbackPreferenceRepository();

    expect(await repository.load(), const GentleFeedbackPreference());
    expect(
      const GentleFeedbackPreference().careLogConfirmation,
      'Wpis zapisano na tym urządzeniu.',
    );
  });

  test(
    'ustawienie jest lokalne i zachowuje wybór po ponownym odczycie',
    () async {
      final repository = GentleFeedbackPreferenceRepository();
      const enabled = GentleFeedbackPreference(enabled: true);

      await repository.save(enabled);

      expect(await repository.load(), enabled);
      expect(
        (await repository.load()).careLogConfirmation,
        'Wpis zapisano. Dziękujemy za ten mały krok.',
      );
    },
  );

  test('komunikat nie używa punktów, serii ani porównań', () {
    final message = const GentleFeedbackPreference(
      enabled: true,
    ).careLogConfirmation;

    expect(message, isNot(contains('punkt')));
    expect(message, isNot(contains('seria')));
    expect(message, isNot(contains('lepiej')));
  });

  test('jawny wpis głosowy otrzymuje potwierdzenie zależne od zgody', () {
    expect(
      const GentleFeedbackPreference().confirmationForCareLog(voiceEntry: true),
      'Zapisano wpis karmienia.',
    );
    expect(
      const GentleFeedbackPreference(
        enabled: true,
      ).confirmationForCareLog(voiceEntry: true),
      'Wpis zapisano. Dziękujemy za ten mały krok.',
    );
  });
}
