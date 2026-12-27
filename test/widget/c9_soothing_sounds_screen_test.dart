import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lullabay/core/design/app_theme.dart';
import 'package:lullabay/presentation/screens/c9_soothing_sounds_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shows the Android-only explanation on other platforms', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildLullabayTheme(dark: false),
        home: const C9SoothingSoundsScreen(),
      ),
    );

    expect(find.textContaining('dostępna tylko na Androidzie'), findsOneWidget);
    expect(find.text('Odtwarzaj'), findsNothing);
  });

  testWidgets('shows a finite timer and a low app-gain control on Android', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildLullabayTheme(dark: false),
        home: const C9SoothingSoundsScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Szum biały'), findsOneWidget);
    expect(find.text('15 min'), findsOneWidget);
    expect(find.textContaining('Ostatnie 30 sekund'), findsOneWidget);
    expect(find.textContaining('nie jest pomiarem decybeli'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Odtwarzaj'), 350);
    await tester.pumpAndSettle();
    expect(find.text('Odtwarzaj'), findsOneWidget);
  });
}
