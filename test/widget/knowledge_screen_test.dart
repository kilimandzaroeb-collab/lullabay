import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/core/providers/content_providers.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/data/repositories/user_profile_repository.dart';
import 'package:lullabay/data/sources/module_json_loader.dart';
import 'package:lullabay/presentation/screens/knowledge_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryProfileRepository extends UserProfileRepository {
  final UserProfile profile;

  _MemoryProfileRepository(this.profile);

  @override
  Future<UserProfile?> getProfile() async => profile;
}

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

    await tester.tap(find.text('Temat: wszystkie'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sen i odpoczynek').last);
    await tester.pumpAndSettle();
    expect(find.text('Temat: Sen i odpoczynek'), findsOneWidget);

    await tester.tap(find.text('Etap: Wszystkie etapy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ciąża'));
    await tester.pumpAndSettle();
    expect(find.text('Brak materiałów dla wybranych filtrów'), findsOneWidget);

    await tester.tap(find.text('Wyczyść'));
    await tester.pumpAndSettle();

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

  testWidgets('pauza ukrywa rekomendacje, ale zostawia katalog do przeglądania', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final profile = UserProfile(
      status: ProfileStatus.paused,
      role: ProfileRole.pregnantPerson,
      dueDate: DateTime(2027, 4, 2),
      interests: const ['Sen dziecka'],
      updatedAt: DateTime(2026, 12, 12),
    );
    final modules = {
      'sleep': ModuleContent(
        moduleId: 'sleep',
        title: 'Sen',
        description: 'Treści o śnie dziecka.',
        referenceBooks: const [],
        stages: const [
          ModuleStageContent(
            ageRange: '0-3 miesiące',
            title: 'Materiał snu',
            content: 'Opis do świadomego przeglądania.',
            tips: ['Wybieraj spokojne rytuały.'],
          ),
        ],
      ),
    };

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          moduleContentsProvider.overrideWith((ref) async => modules),
          userProfileRepositoryProvider.overrideWith(
            (ref) => _MemoryProfileRepository(profile),
          ),
        ],
        child: const MaterialApp(home: KnowledgeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Polecane dla Ciebie'), findsNothing);
    expect(find.text('Materiały do odkrycia'), findsNothing);
    expect(find.text('Wszystkie materiały'), findsOneWidget);
    expect(find.text('Materiał snu'), findsOneWidget);
  });

  testWidgets('wyszukiwarka katalogu rozumie potoczne synonimy', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final modules = {
      'sleep': ModuleContent(
        moduleId: 'sleep',
        title: 'Sen',
        description: 'Rytm snu i odpoczynek dziecka.',
        referenceBooks: const [],
        stages: const [
          ModuleStageContent(
            ageRange: '0-3 miesiące',
            title: 'Rytuały przed snem',
            content: 'Spokojne czynności mogą poprzedzać sen.',
            tips: ['Wprowadź rytuał przed snem.'],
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

    final searchField = find.byType(TextField).first;
    await tester.enterText(searchField, 'spanko');
    await tester.pumpAndSettle();

    expect(find.text('Rytuały przed snem'), findsOneWidget);
  });
}
