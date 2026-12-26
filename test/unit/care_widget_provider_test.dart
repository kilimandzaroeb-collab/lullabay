import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lullabay/core/providers/care_entry_provider.dart';
import 'package:lullabay/core/providers/care_widget_provider.dart';
import 'package:lullabay/core/services/care_widget_platform_bridge.dart';
import 'package:lullabay/data/models/care_entry.dart';
import 'package:lullabay/data/repositories/care_entry_repository.dart';
import 'package:lullabay/data/repositories/care_widget_preference_repository.dart';

class _MemoryCareWidgetPreferenceRepository
    extends CareWidgetPreferenceRepository {
  bool enabled = false;

  @override
  Future<bool> loadEnabled() async => enabled;

  @override
  Future<void> saveEnabled(bool value) async {
    enabled = value;
  }
}

class _MemoryCareEntryRepository extends CareEntryRepository {
  List<CareEntry> entries = [];

  @override
  Future<List<CareEntry>> getEntries() async => entries;

  @override
  Future<void> saveEntries(List<CareEntry> value) async {
    entries = List<CareEntry>.of(value);
  }

  @override
  Future<void> deleteAll() async {
    entries = [];
  }
}

class _RecordingCareWidgetBridge extends CareWidgetPlatformBridge {
  int refreshCount = 0;

  @override
  Future<void> refreshWidget() async {
    refreshCount++;
  }
}

void main() {
  test(
    'opt-in state starts off, persists changes, and refreshes the widget',
    () async {
      final preferences = _MemoryCareWidgetPreferenceRepository();
      final bridge = _RecordingCareWidgetBridge();
      final container = ProviderContainer(
        overrides: [
          careWidgetPreferenceRepositoryProvider.overrideWith(
            (ref) => preferences,
          ),
          careWidgetPlatformBridgeProvider.overrideWith((ref) => bridge),
        ],
      );
      addTearDown(container.dispose);

      expect(await container.read(careWidgetEnabledProvider.future), isFalse);

      await container.read(careWidgetEnabledProvider.notifier).setEnabled(true);
      expect(preferences.enabled, isTrue);
      expect(container.read(careWidgetEnabledProvider).asData?.value, isTrue);
      expect(bridge.refreshCount, 1);

      await container
          .read(careWidgetEnabledProvider.notifier)
          .setEnabled(false);
      expect(preferences.enabled, isFalse);
      expect(container.read(careWidgetEnabledProvider).asData?.value, isFalse);
      expect(bridge.refreshCount, 2);
    },
  );

  test(
    'adding, editing, and removing local entries refreshes the widget after save',
    () async {
      final repository = _MemoryCareEntryRepository();
      final bridge = _RecordingCareWidgetBridge();
      final container = ProviderContainer(
        overrides: [
          careEntryRepositoryProvider.overrideWith((ref) => repository),
          careWidgetPlatformBridgeProvider.overrideWith((ref) => bridge),
        ],
      );
      addTearDown(container.dispose);

      await container.read(careEntriesProvider.future);
      final notifier = container.read(careEntriesProvider.notifier);
      final entry = CareEntry(
        id: 'feeding-1',
        type: CareEntryType.feeding,
        startedAt: DateTime(2026, 12, 12, 10),
      );

      await notifier.upsert(entry);
      expect(repository.entries.single.id, entry.id);
      expect(bridge.refreshCount, 1);

      final editedEntry = CareEntry(
        id: entry.id,
        type: entry.type,
        startedAt: DateTime(2026, 12, 12, 11),
      );
      await notifier.upsert(editedEntry);
      expect(repository.entries, hasLength(1));
      expect(repository.entries.single.startedAt, editedEntry.startedAt);
      expect(bridge.refreshCount, 2);

      await notifier.delete(entry.id);
      expect(repository.entries, isEmpty);
      expect(bridge.refreshCount, 3);

      await notifier.upsert(entry);
      await notifier.deleteAll();
      expect(repository.entries, isEmpty);
      expect(bridge.refreshCount, 5);
    },
  );
}
