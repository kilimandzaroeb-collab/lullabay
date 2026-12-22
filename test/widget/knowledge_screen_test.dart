import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/core/providers/content_providers.dart';
import 'package:lullabay/data/sources/module_json_loader.dart';
import 'package:lullabay/presentation/screens/knowledge_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('katalog filtruje długie materiały i pozwala wyczyścić filtr', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final longText = List.filled(1000, 'sen').join(' ');
    final modules = {
      'sleep': ModuleContent(
        moduleId: 'sleep',
        title: 'Sen',
        description: 'Sen dziecka',
        referenceBooks: const [],
        stages: [
          const ModuleStageContent(
            ageRange: '0-3 miesiące',
            title: 'Krótki materiał',
            content: 'Krótka wskazówka na dziś.',
            tips: ['Wybieraj spokojne rytuały.'],
          ),
          ModuleStageContent(
            ageRange: '3-6 miesięcy',
            title: 'Długi materiał',
            content: longText,
            tips: const [],
          ),
        ],
      ),
    };

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          moduleContentsProvider.overrideWith((ref) async => modules),
        ],
        child: const MaterialApp(home: KnowledgeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sen i odpoczynek'), findsOneWidget);
    expect(find.text('Długi materiał'), findsOneWidget);
    expect(find.text('Krótki materiał'), findsWidgets);

    final shortReadFilter = find.widgetWithText(FilterChip, 'Czas: <5 min');
    await tester.ensureVisible(shortReadFilter);
    await tester.tap(shortReadFilter);
    await tester.pumpAndSettle();

    expect(find.text('Długi materiał'), findsNothing);
    expect(find.text('Krótki materiał'), findsOneWidget);

    final favoriteButton = find.byTooltip('Zapisz w ulubionych');
    expect(favoriteButton, findsOneWidget);
    await tester.ensureVisible(favoriteButton);
    final favoriteTargetSize = tester.getSize(favoriteButton);
    expect(favoriteTargetSize.width, greaterThanOrEqualTo(48));
    expect(favoriteTargetSize.height, greaterThanOrEqualTo(48));

    await tester.ensureVisible(find.text('Wyczyść'));
    await tester.tap(find.text('Wyczyść'));
    await tester.pumpAndSettle();

    expect(find.text('Długi materiał'), findsOneWidget);
    expect(find.text('Krótki materiał'), findsWidgets);
  });
}
