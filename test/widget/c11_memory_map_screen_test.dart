import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/core/providers/c11_memory_place_provider.dart';
import 'package:lullabay/core/providers/c11_tile_provider.dart';
import 'package:lullabay/core/services/c11_one_time_location_service.dart';
import 'package:lullabay/data/models/c11_memory_place.dart';
import 'package:lullabay/presentation/screens/c11_memory_map_screen.dart';
import 'package:package_info_plus/package_info_plus.dart';

class TransparentTileProvider extends TileProvider {
  static final _transparentPng = Uint8List.fromList(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+nm9sAAAAASUVORK5CYII=',
    ),
  );

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(_transparentPng);
}

class FakeC11LocationService implements C11OneTimeLocationService {
  int requestCount = 0;

  @override
  Future<C11LocationFix> getCurrentPosition() async {
    requestCount++;
    return const C11LocationFix(
      latitude: 53.0,
      longitude: 18.0,
      accuracyMeters: 12,
    );
  }

  @override
  Future<bool> openAppSettings() async => true;
}

class FakeC11MemoryPlacesNotifier extends C11MemoryPlacesNotifier {
  @override
  Future<List<C11MemoryPlace>> build() async => const [];

  @override
  Future<void> add(C11MemoryPlace place) async {
    final current = state.asData?.value ?? const <C11MemoryPlace>[];
    state = AsyncData([...current, place]);
  }
}

void main() {
  late TargetPlatform? previousPlatformOverride;

  setUp(() {
    previousPlatformOverride = debugDefaultTargetPlatformOverride;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    PackageInfo.setMockInitialValues(
      appName: 'Lullabay',
      packageName: 'com.example.lullabay',
      version: '0.0.1',
      buildNumber: '1',
      buildSignature: 'test',
    );
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = previousPlatformOverride;
  });

  testWidgets(
    'does not request location on open or map enable; a location tap requests once',
    (tester) async {
      final locationService = FakeC11LocationService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            c11MemoryPlacesProvider.overrideWith(
              FakeC11MemoryPlacesNotifier.new,
            ),
            c11OneTimeLocationServiceProvider.overrideWithValue(
              locationService,
            ),
            c11TileProviderFactoryProvider.overrideWithValue(
              ({required String packageName, required String version}) =>
                  TransparentTileProvider(),
            ),
          ],
          child: const MaterialApp(home: C11MemoryMapScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(locationService.requestCount, 0);
      expect(find.text('Prywatność lokalizacji'), findsOneWidget);
      expect(find.text('Wczytaj mapę OpenStreetMap'), findsOneWidget);

      await tester.tap(find.text('Wczytaj mapę OpenStreetMap'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(locationService.requestCount, 0);
      expect(find.text('Użyj bieżącej lokalizacji raz'), findsOneWidget);
      await tester.ensureVisible(find.text('Użyj bieżącej lokalizacji raz'));

      await tester.tap(find.text('Użyj bieżącej lokalizacji raz'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(locationService.requestCount, 1);
      expect(find.textContaining('Ustawiono roboczą pinezkę'), findsOneWidget);
      expect(find.text('Dodaj wspomnienie w tym punkcie'), findsOneWidget);
    },
  );
}
