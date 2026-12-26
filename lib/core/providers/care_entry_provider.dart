import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lullabay/core/providers/care_widget_provider.dart';
import 'package:lullabay/data/models/care_entry.dart';
import 'package:lullabay/data/repositories/care_entry_repository.dart';

final careEntryRepositoryProvider = Provider<CareEntryRepository>(
  (ref) => CareEntryRepository(),
);

/// Local, offline-first care log. Entries are never uploaded or shared.
final careEntriesProvider =
    AsyncNotifierProvider<CareEntriesNotifier, List<CareEntry>>(
      CareEntriesNotifier.new,
    );

class CareEntriesNotifier extends AsyncNotifier<List<CareEntry>> {
  @override
  Future<List<CareEntry>> build() {
    return ref.read(careEntryRepositoryProvider).getEntries();
  }

  Future<void> upsert(CareEntry entry) async {
    final repository = ref.read(careEntryRepositoryProvider);
    final current = state.asData?.value ?? await repository.getEntries();
    final updated = [...current.where((item) => item.id != entry.id), entry]
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    await repository.saveEntries(updated);
    state = AsyncData(updated);
    await ref.read(careWidgetPlatformBridgeProvider).refreshWidget();
  }

  Future<void> delete(String id) async {
    final repository = ref.read(careEntryRepositoryProvider);
    final current = state.asData?.value ?? await repository.getEntries();
    final updated = current.where((entry) => entry.id != id).toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    await repository.saveEntries(updated);
    state = AsyncData(updated);
    await ref.read(careWidgetPlatformBridgeProvider).refreshWidget();
  }

  Future<void> deleteAll() async {
    await ref.read(careEntryRepositoryProvider).deleteAll();
    state = const AsyncData<List<CareEntry>>([]);
    await ref.read(careWidgetPlatformBridgeProvider).refreshWidget();
  }
}
