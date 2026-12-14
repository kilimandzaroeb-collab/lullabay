import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lullabay/data/models/module_model.dart';
import 'package:lullabay/data/sources/module_json_loader.dart';

/// Wczytane treści wszystkich modułów MVP (z lokalnych assets, offline-first).
final moduleContentsProvider =
    FutureProvider<Map<String, ModuleContent>>((ref) async {
  final loader = ModuleJsonLoader();
  return loader.loadAll(mvpModules.map((module) => module.id).toList());
});
