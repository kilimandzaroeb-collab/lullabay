import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'package:lullabay/core/services/c11_one_time_location_service.dart';
import 'package:lullabay/data/models/c11_memory_place.dart';
import 'package:lullabay/data/repositories/c11_memory_place_repository.dart';

final c11MemoryPlaceRepositoryProvider = Provider<C11MemoryPlaceRepository>(
  (ref) =>
      C11MemoryPlaceRepository(directoryLoader: getApplicationSupportDirectory),
);

final c11MemoryPlacesProvider =
    AsyncNotifierProvider<C11MemoryPlacesNotifier, List<C11MemoryPlace>>(
      C11MemoryPlacesNotifier.new,
    );

final c11OneTimeLocationServiceProvider = Provider<C11OneTimeLocationService>(
  (ref) => GeolocatorC11OneTimeLocationService(),
);

class C11MemoryPlacesNotifier extends AsyncNotifier<List<C11MemoryPlace>> {
  @override
  Future<List<C11MemoryPlace>> build() {
    return ref.watch(c11MemoryPlaceRepositoryProvider).getPlaces();
  }

  Future<void> add(C11MemoryPlace place) async {
    if (!place.isValid) {
      throw ArgumentError.value(place, 'place', 'Invalid C11 memory pin.');
    }

    final repository = ref.read(c11MemoryPlaceRepositoryProvider);
    final current = state.asData?.value ?? await repository.getPlaces();
    final updated = [...current.where((item) => item.id != place.id), place]
      ..sort((a, b) => a.eventDate.compareTo(b.eventDate));
    await repository.savePlaces(updated);
    state = AsyncData(updated);
  }

  Future<void> delete(String id) async {
    final repository = ref.read(c11MemoryPlaceRepositoryProvider);
    final current = state.asData?.value ?? await repository.getPlaces();
    final updated = current.where((place) => place.id != id).toList()
      ..sort((a, b) => a.eventDate.compareTo(b.eventDate));
    await repository.savePlaces(updated);
    state = AsyncData(updated);
  }

  Future<void> deleteAll() async {
    await ref.read(c11MemoryPlaceRepositoryProvider).deleteAll();
    state = const AsyncData<List<C11MemoryPlace>>([]);
  }
}
