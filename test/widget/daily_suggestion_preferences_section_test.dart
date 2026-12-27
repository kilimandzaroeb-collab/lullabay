import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/core/design/app_theme.dart';
import 'package:lullabay/core/providers/daily_suggestion_provider.dart';
import 'package:lullabay/data/models/daily_suggestion_settings.dart';
import 'package:lullabay/presentation/widgets/suggestion_preferences_section.dart';

class _FakeDailySuggestionSettingsNotifier
    extends DailySuggestionSettingsNotifier {
  _FakeDailySuggestionSettingsNotifier(this.settings);

  DailySuggestionSettings settings;

  @override
  Future<DailySuggestionSettings> build() async => settings;

  @override
  Future<bool> setLocalDutyModeActive(bool active) async {
    settings = settings.withLocalDutyModeActive(active);
    state = AsyncData(settings);
    return true;
  }
}

void main() {
  testWidgets('ustawienia pokazują lokalny zakres dyżuru i nie kasują zgody', (
    tester,
  ) async {
    final previousPlatform = debugDefaultTargetPlatformOverride;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() {
      debugDefaultTargetPlatformOverride = previousPlatform;
    });

    final notifier = _FakeDailySuggestionSettingsNotifier(
      DailySuggestionSettings.defaults
          .withNotificationsEnabled(true)
          .withAdaptiveTimeEnabled(true),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dailySuggestionSettingsProvider.overrideWith(() => notifier),
          dailySuggestionRecentOpenCountProvider.overrideWith((ref) async => 0),
          dailySuggestionEffectiveTimeMinutesProvider.overrideWith(
            (ref) async => 10 * 60,
          ),
        ],
        child: MaterialApp(
          theme: buildLullabayTheme(dark: false),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: SuggestionPreferencesSection(
                pregnancyContentPaused: false,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    const dutyTitle = 'Tryb dyżuru — tylko na tym urządzeniu';
    expect(find.text(dutyTitle), findsOneWidget);
    expect(find.textContaining('Nie synchronizuje statusu'), findsOneWidget);

    final dutyTile = find.ancestor(
      of: find.text(dutyTitle),
      matching: find.byType(SwitchListTile),
    );
    expect(dutyTile, findsOneWidget);
    await tester.tap(dutyTile);
    await tester.pumpAndSettle();

    expect(notifier.settings.localDutyModeActive, isTrue);
    expect(notifier.settings.notificationsEnabled, isTrue);
    expect(notifier.settings.adaptiveTimeEnabled, isTrue);
    expect(
      find.textContaining('Aktywny. Wstrzymuje wyłącznie'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Twoja dotychczasowa zgoda jest zachowana. Wyłącz tryb dyżuru, aby zmienić to ustawienie.',
      ),
      findsOneWidget,
    );

    await tester.tap(dutyTile);
    await tester.pumpAndSettle();
    expect(notifier.settings.localDutyModeActive, isFalse);
    expect(notifier.settings.notificationsEnabled, isTrue);
    expect(notifier.settings.adaptiveTimeEnabled, isTrue);
  });
}
