import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/core/providers/night_summary_provider.dart';
import 'package:lullabay/core/settings/night_summary_preference.dart';
import 'package:lullabay/data/repositories/night_summary_preference_repository.dart';
import 'package:lullabay/presentation/widgets/night_summary_preferences_section.dart';

class _MemoryNightSummaryPreferenceRepository
    extends NightSummaryPreferenceRepository {
  NightSummaryPreference preference = const NightSummaryPreference();

  @override
  Future<NightSummaryPreference> load() async => preference;

  @override
  Future<void> save(NightSummaryPreference value) async {
    preference = value;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('keeps the feature and every category opt-in by default', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1080, 2600);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repository = _MemoryNightSummaryPreferenceRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          nightSummaryPreferenceRepositoryProvider.overrideWithValue(
            repository,
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: NightSummaryPreferencesSection()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isFalse,
    );
    for (final label in ['Zapisany sen', 'Karmienia', 'Pieluchy']) {
      expect(
        tester
            .widget<CheckboxListTile>(
              find.widgetWithText(CheckboxListTile, label),
            )
            .value,
        isFalse,
      );
    }

    await tester.tap(find.text('Zapisany sen'));
    await tester.pump();
    await tester.pump();

    expect(repository.preference.includeSleep, isTrue);
    expect(repository.preference.enabled, isFalse);
    expect(repository.preference.includeFeeding, isFalse);
    expect(repository.preference.includeDiaper, isFalse);
  });
}
