import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lullabay/core/settings/night_feeding_preference.dart';
import 'package:lullabay/presentation/widgets/night_feeding_preferences_section.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpPreferences(WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: NightFeedingPreferencesSection(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('harmonogram jest domyślnie wyłączony i pokazuje czas lokalny', (
    tester,
  ) async {
    await pumpPreferences(tester);

    final scheduleSwitch = tester.widget<SwitchListTile>(
      find.byType(SwitchListTile),
    );
    expect(scheduleSwitch.value, isFalse);
    expect(find.text('Od 23:00'), findsOneWidget);
    expect(find.text('Do 06:00'), findsOneWidget);
    expect(find.textContaining('lokalnej strefy urządzenia'), findsOneWidget);
    expect(
      find.textContaining('nie uruchamia dźwięku ani powiadomień'),
      findsOneWidget,
    );
  });

  testWidgets('ręczne nadpisanie zmienia tryb bez zmiany harmonogramu', (
    tester,
  ) async {
    await pumpPreferences(tester);

    final initialSegments = tester
        .widget<SegmentedButton<NightFeedingManualOverride>>(
          find.byType(SegmentedButton<NightFeedingManualOverride>),
        );
    expect(initialSegments.selected, {NightFeedingManualOverride.automatic});

    await tester.tap(find.text('Włącz'));
    await tester.pump();

    final updatedSegments = tester
        .widget<SegmentedButton<NightFeedingManualOverride>>(
          find.byType(SegmentedButton<NightFeedingManualOverride>),
        );
    expect(updatedSegments.selected, {NightFeedingManualOverride.forceOn});
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isFalse,
    );
  });
}
