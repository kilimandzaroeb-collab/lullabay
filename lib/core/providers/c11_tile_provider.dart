import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef C11TileProviderFactory =
    TileProvider Function({
      required String packageName,
      required String version,
    });

/// Creates the online tile provider only after the user explicitly enables
/// the map. Normal tile caching follows server headers and is bounded to 32 MiB.
final c11TileProviderFactoryProvider = Provider<C11TileProviderFactory>((ref) {
  return ({required packageName, required version}) {
    final tileCache = BuiltInMapCachingProvider.getOrCreateInstance(
      maxCacheSize: 32 * 1024 * 1024,
      // Leave overrideFreshAge unset: respect the server's HTTP cache headers.
    );
    return NetworkTileProvider(
      headers: {'User-Agent': 'Lullabay/$version ($packageName)'},
      cachingProvider: tileCache,
    );
  };
});
