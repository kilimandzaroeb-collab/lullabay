import 'dart:convert';
import 'dart:io';

import '../models/c11_memory_place.dart';

/// Durable, app-private local storage for C11 memory pins.
class C11MemoryPlaceRepository {
  static const fileName = 'lullabay_c11_memory_places_v1.json';

  final Future<Directory> Function() _directoryLoader;

  C11MemoryPlaceRepository({
    required Future<Directory> Function() directoryLoader,
  }) : _directoryLoader = directoryLoader;

  Future<File> _storageFile() async {
    final directory = await _directoryLoader();
    await directory.create(recursive: true);
    return File('${directory.path}/$fileName');
  }

  Future<List<C11MemoryPlace>> getPlaces() async {
    final file = await _storageFile();
    if (!await file.exists()) return [];

    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! List) return [];
      final places = <C11MemoryPlace>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        try {
          places.add(C11MemoryPlace.fromJson(Map<String, dynamic>.from(item)));
        } catch (_) {
          // Keep valid local records if one legacy/corrupt pin cannot be read.
        }
      }
      places.sort((a, b) => a.eventDate.compareTo(b.eventDate));
      return places;
    } on FormatException {
      return [];
    }
  }

  Future<void> savePlaces(List<C11MemoryPlace> places) async {
    if (places.any((place) => !place.isValid)) {
      throw ArgumentError.value(places, 'places', 'Invalid C11 memory pin.');
    }

    final file = await _storageFile();
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(
      jsonEncode(places.map((place) => place.toJson()).toList()),
      flush: true,
    );
    try {
      await temporary.rename(file.path);
    } on FileSystemException {
      if (await file.exists()) await file.delete();
      await temporary.rename(file.path);
    }
  }

  Future<void> deleteAll() async {
    final file = await _storageFile();
    if (await file.exists()) await file.delete();
    final temporary = File('${file.path}.tmp');
    if (await temporary.exists()) await temporary.delete();
  }
}
