import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/core/providers/gentle_feedback_provider.dart';
import 'package:lullabay/core/settings/gentle_feedback_preference.dart';
import 'package:lullabay/data/repositories/gentle_feedback_preference_repository.dart';

class _MemoryPreferenceRepository extends GentleFeedbackPreferenceRepository {
  GentleFeedbackPreference preference = const GentleFeedbackPreference();
  final writes = <GentleFeedbackPreference>[];

  @override
  Future<GentleFeedbackPreference> load() async => preference;

  @override
  Future<void> save(GentleFeedbackPreference value) async {
    preference = value;
    writes.add(value);
  }
}

void main() {
  test('przełącznik zmienia i zapisuje stan preferencji', () async {
    final repository = _MemoryPreferenceRepository();
    final container = ProviderContainer(
      overrides: [
        gentleFeedbackPreferenceRepositoryProvider.overrideWith(
          (ref) => repository,
        ),
      ],
    );
    addTearDown(container.dispose);

    expect(
      await container.read(gentleFeedbackPreferenceProvider.future),
      const GentleFeedbackPreference(),
    );

    await container
        .read(gentleFeedbackPreferenceProvider.notifier)
        .setEnabled(true);

    expect(
      container.read(gentleFeedbackPreferenceProvider).asData?.value.enabled,
      isTrue,
    );
    expect(repository.preference.enabled, isTrue);
    expect(repository.writes, hasLength(1));
  });
}
