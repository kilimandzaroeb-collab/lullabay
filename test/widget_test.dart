import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // AppRouter i provider profilu korzystają z lokalnego SharedPreferences.
    // W teście używamy pamięciowego zamiennika zamiast platformowego pluginu.
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('nowy użytkownik trafia do onboardingu Lullabay', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LullabayApp()));
    await tester.pumpAndSettle();

    expect(find.text('Witaj w Lullabay'), findsOneWidget);
    expect(find.text('Pokaż aplikację bliskiej osobie'), findsNothing);
  });

  testWidgets('systemowy Wstecz cofa krok onboardingu', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LullabayApp()));
    await tester.pumpAndSettle();
    expect(find.text('Krok 1 z 5'), findsOneWidget);

    await tester.tap(find.text('Dopasuj aplikację do siebie'));
    await tester.pumpAndSettle();
    expect(find.text('Krok 2 z 5'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Krok 1 z 5'), findsOneWidget);
  });

  testWidgets('wybór ciemnego motywu w Profilu zmienia i zapisuje ustawienie', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'lullabay_user_profile': jsonEncode({
        'status': 'knowledge',
        'updatedAt': '2026-12-12T00:00:00.000',
      }),
    });

    await tester.pumpWidget(const ProviderScope(child: LullabayApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profil').last);
    await tester.pumpAndSettle();

    expect(find.text('Wygląd aplikacji'), findsOneWidget);
    final themeSelector = find.byType(SegmentedButton);
    await tester.ensureVisible(themeSelector);
    expect(tester.getSize(themeSelector).height, greaterThanOrEqualTo(48));
    expect(
      find.descendant(of: themeSelector, matching: find.text('Jasny')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: themeSelector, matching: find.text('Ciemny')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: themeSelector, matching: find.text('System')),
      findsNothing,
    );
    expect(find.text('Pokaż aplikację bliskiej osobie'), findsNothing);
    expect(find.text('Trzy zadania dla bliskiej osoby'), findsNothing);
    await tester.tap(find.text('Ciemny'));
    await tester.pumpAndSettle();

    final heading = tester.element(find.text('Wygląd aplikacji'));
    expect(Theme.of(heading).brightness, Brightness.dark);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('lullabay.theme_mode.v1'), 'dark');
  });
}
