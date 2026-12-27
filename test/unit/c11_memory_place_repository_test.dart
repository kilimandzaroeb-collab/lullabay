import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/models/c11_memory_place.dart';
import 'package:lullabay/data/repositories/c11_memory_place_repository.dart';

void main() {
  late Directory temporaryDirectory;
  late C11MemoryPlaceRepository repository;

  C11MemoryPlace makePlace(String id, DateTime eventDate) => C11MemoryPlace(
    id: id,
    kind: C11MemoryPlaceKind.visit,
    title: 'Spacer',
    eventDate: eventDate,
    latitude: 53.0,
    longitude: 18.0,
    createdAt: DateTime.utc(2025, 1, 1),
  );

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp('c11-test-');
    repository = C11MemoryPlaceRepository(
      directoryLoader: () async => temporaryDirectory,
    );
  });

  tearDown(() async {
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  test('returns empty list when no local store exists', () async {
    expect(await repository.getPlaces(), isEmpty);
  });

  test('persists pins and returns them sorted by event date', () async {
    final older = makePlace('older', DateTime.utc(2024, 1, 1));
    final newer = makePlace('newer', DateTime.utc(2025, 1, 1));

    await repository.savePlaces([newer, older]);

    expect((await repository.getPlaces()).map((place) => place.id), [
      'older',
      'newer',
    ]);
  });

  test(
    'skips individual invalid records while retaining valid local records',
    () async {
      final file = File(
        '${temporaryDirectory.path}/${C11MemoryPlaceRepository.fileName}',
      );
      await file.writeAsString(
        '{"valid":[{"id":"bad","title":"x"}]}'
        '[]',
      );
      expect(await repository.getPlaces(), isEmpty);

      await file.writeAsString(
        '[{"id":"broken"},${_jsonFor(makePlace('ok', DateTime.utc(2024)))}]',
      );
      expect((await repository.getPlaces()).map((place) => place.id), ['ok']);
    },
  );

  test('deleteAll removes local records', () async {
    await repository.savePlaces([makePlace('one', DateTime.utc(2025))]);
    await repository.deleteAll();
    expect(await repository.getPlaces(), isEmpty);
  });
}

String _jsonFor(C11MemoryPlace place) =>
    '{"id":"${place.id}","kind":"${place.kind.name}",'
    '"title":"${place.title}",'
    '"eventDate":"${place.eventDate.toIso8601String()}",'
    '"latitude":${place.latitude},"longitude":${place.longitude},'
    '"createdAt":"${place.createdAt.toIso8601String()}"}';
