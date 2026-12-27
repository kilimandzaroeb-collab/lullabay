import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lullabay/core/design/app_theme.dart';
import 'package:lullabay/core/providers/care_entry_provider.dart';
import 'package:lullabay/data/models/care_entry.dart';
import 'package:lullabay/data/repositories/care_entry_repository.dart';
import 'package:lullabay/presentation/screens/c10_monthly_comparison_screen.dart';

class _MemoryCareEntryRepository extends CareEntryRepository {
  final List<CareEntry> entries;

  _MemoryCareEntryRepository(this.entries);

  @override
  Future<List<CareEntry>> getEntries() async => entries;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shows the chosen metric for current and previous months', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1080, 2600);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repository = _MemoryCareEntryRepository([
      _entry(
        'previous-feeding-1',
        CareEntryType.feeding,
        DateTime(2026, 11, 4),
      ),
      _entry(
        'previous-feeding-2',
        CareEntryType.feeding,
        DateTime(2026, 11, 5),
      ),
      _entry('current-feeding', CareEntryType.feeding, DateTime(2026, 12, 2)),
      CareEntry(
        id: 'previous-sleep',
        type: CareEntryType.sleep,
        startedAt: DateTime(2026, 11, 20, 20),
        endedAt: DateTime(2026, 11, 20, 22),
      ),
      CareEntry(
        id: 'current-sleep',
        type: CareEntryType.sleep,
        startedAt: DateTime(2026, 12, 3, 1),
        endedAt: DateTime(2026, 12, 3, 2),
      ),
      _entry('incomplete-sleep', CareEntryType.sleep, DateTime(2026, 12, 7, 2)),
      _entry('previous-diaper', CareEntryType.diaper, DateTime(2026, 11, 10)),
      _entry('current-diaper-1', CareEntryType.diaper, DateTime(2026, 12, 4)),
      _entry('current-diaper-2', CareEntryType.diaper, DateTime(2026, 12, 5)),
    ]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [careEntryRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          theme: buildLullabayTheme(dark: false),
          home: C10MonthlyComparisonScreen(now: DateTime(2026, 12, 12, 14, 30)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1–12 grudnia 2026 · do 14:30'), findsOneWidget);
    expect(find.text('1–30 listopada 2026'), findsOneWidget);
    expect(find.text('1 zapisane karmienie'), findsOneWidget);
    expect(find.text('2 zapisane karmienia'), findsOneWidget);
    expect(
      find.textContaining('Bieżący miesiąc jest niepełny'),
      findsOneWidget,
    );

    await tester.tap(find.text('Sen'));
    await tester.pumpAndSettle();
    expect(find.text('Znany łączny czas: 1 godz. 0 min'), findsOneWidget);
    expect(find.text('Znany łączny czas: 2 godz. 0 min'), findsOneWidget);
    expect(find.text('1 niepełny wpis snu pominięto.'), findsOneWidget);

    await tester.tap(find.text('Pieluchy'));
    await tester.pumpAndSettle();
    expect(find.text('2 zapisane pieluchy'), findsOneWidget);
    expect(find.text('1 zapisana pielucha'), findsOneWidget);
  });

  testWidgets(
    'shows missing log data without interpreting it as zero activity',
    (tester) async {
      final repository = _MemoryCareEntryRepository(const []);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            careEntryRepositoryProvider.overrideWithValue(repository),
          ],
          child: MaterialApp(
            theme: buildLullabayTheme(dark: false),
            home: C10MonthlyComparisonScreen(
              now: DateTime(2026, 12, 12, 14, 30),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Brak zapisów w dzienniku w tym okresie.'),
        findsNWidgets(2),
      );
      expect(find.text('0 zapisane karmienia'), findsNothing);
      await tester.scrollUntilVisible(
        find.textContaining('Brak wpisu nie oznacza'),
        350,
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Brak wpisu nie oznacza'), findsOneWidget);
    },
  );
}

CareEntry _entry(String id, CareEntryType type, DateTime startedAt) =>
    CareEntry(id: id, type: type, startedAt: startedAt);
