import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/care_entry.dart';

/// Offline-first persistence for private care records on this device.
class CareEntryRepository {
  static const storageKey = 'lullabay_care_entries_v1';

  Future<List<CareEntry>> getEntries() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final entries = <CareEntry>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        try {
          entries.add(CareEntry.fromJson(Map<String, dynamic>.from(item)));
        } catch (_) {
          // Keep valid records even if one legacy/corrupt item cannot be read.
        }
      }
      entries.sort((a, b) => b.startedAt.compareTo(a.startedAt));
      return entries;
    } on FormatException {
      return [];
    }
  }

  Future<void> saveEntries(List<CareEntry> entries) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      storageKey,
      jsonEncode(entries.map((entry) => entry.toJson()).toList()),
    );
    if (!saved) throw StateError('Could not persist care entries.');
  }

  Future<void> deleteAll() async {
    final preferences = await SharedPreferences.getInstance();
    final removed = await preferences.remove(storageKey);
    if (!removed) throw StateError('Could not remove care entries.');
  }
}
