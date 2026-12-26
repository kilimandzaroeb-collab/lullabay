import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lullabay/data/models/care_entry.dart';
import 'package:lullabay/data/repositories/care_entry_repository.dart';
import 'package:lullabay/presentation/screens/health_timeline_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'timeline shows only B8 categories and requires explicit selection',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await CareEntryRepository().saveEntries([
        CareEntry(
          id: 'exam-1',
          type: CareEntryType.exam,
          startedAt: DateTime(2026, 12, 12, 10),
          title: 'Badanie użytkownika',
        ),
        CareEntry(
          id: 'feeding-1',
          type: CareEntryType.feeding,
          startedAt: DateTime(2026, 12, 12, 9),
          title: 'Karmienie poza osią B8',
        ),
      ]);

      final router = GoRouter(
        initialLocation: '/timeline',
        routes: [
          GoRoute(
            path: '/timeline',
            builder: (context, state) => const HealthTimelineScreen(),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(child: MaterialApp.router(routerConfig: router)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Badanie użytkownika'), findsOneWidget);
      expect(find.text('Badanie'), findsOneWidget);
      expect(find.text('Karmienie poza osią B8'), findsNothing);
      expect(find.textContaining('Nic nie jest zaznaczone'), findsOneWidget);

      final exportButton = find.widgetWithText(
        FilledButton,
        'Podgląd i PDF (0)',
      );
      expect(exportButton, findsOneWidget);
      expect(tester.widget<FilledButton>(exportButton).onPressed, isNull);

      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();

      final selectedExportButton = find.widgetWithText(
        FilledButton,
        'Podgląd i PDF (1)',
      );
      expect(selectedExportButton, findsOneWidget);
      expect(
        tester.widget<FilledButton>(selectedExportButton).onPressed,
        isNotNull,
      );
    },
  );
}
