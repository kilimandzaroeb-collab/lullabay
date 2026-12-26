import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lullabay/data/repositories/care_widget_preference_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'widget is disabled by default and stores only an explicit choice',
    () async {
      final repository = CareWidgetPreferenceRepository();

      expect(await repository.loadEnabled(), isFalse);

      await repository.saveEnabled(true);
      expect(await repository.loadEnabled(), isTrue);

      await repository.saveEnabled(false);
      expect(await repository.loadEnabled(), isFalse);
    },
  );
}
