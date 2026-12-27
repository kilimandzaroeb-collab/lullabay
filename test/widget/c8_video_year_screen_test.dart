import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lullabay/core/design/app_theme.dart';
import 'package:lullabay/core/providers/c8_video_providers.dart';
import 'package:lullabay/core/providers/night_feeding_provider.dart';
import 'package:lullabay/data/models/c8_video_project.dart';
import 'package:lullabay/presentation/screens/c8_video_year_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shows the unsupported-platform message outside Android', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          c8VideoProjectProvider.overrideWith((ref) async => C8VideoProject()),
          localClockProvider.overrideWith(
            (ref) => Stream.value(DateTime(2026, 12, 12, 12)),
          ),
        ],
        child: MaterialApp(
          theme: buildLullabayTheme(dark: false),
          home: const C8VideoYearScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('obsługiwane tylko na Androidzie'),
      findsOneWidget,
    );
    expect(find.text('Nagraj dzisiejszy klip'), findsNothing);
  });

  testWidgets(
    'shows the local-daily capture limit and empty-project note on Android',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            c8VideoProjectProvider.overrideWith(
              (ref) async => C8VideoProject(),
            ),
            localClockProvider.overrideWith(
              (ref) => Stream.value(DateTime(2026, 12, 12, 12)),
            ),
          ],
          child: MaterialApp(
            theme: buildLullabayTheme(dark: false),
            home: const C8VideoYearScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nagraj dzisiejszy klip'), findsOneWidget);
      expect(find.text('Jeszcze nie ma klipów'), findsOneWidget);
      expect(find.textContaining('Bez przypomnień'), findsOneWidget);
    },
  );
}
