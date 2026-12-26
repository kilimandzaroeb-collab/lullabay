import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/models/parent_voice_story.dart';
import 'package:lullabay/data/repositories/parent_voice_story_repository.dart';
import 'package:lullabay/presentation/screens/parent_voice_stories_screen.dart';

class _MemoryParentVoiceStoryRepository extends ParentVoiceStoryRepository {
  _MemoryParentVoiceStoryRepository()
    : super(rootPathProvider: _unusedRootPath);

  static Future<String> _unusedRootPath() async => '/unused-in-widget-test';

  @override
  bool get isSupported => true;

  @override
  Future<List<ParentVoiceStory>> list() async => const [];
}

void main() {
  testWidgets('explains local-only recording and opens the story form', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ParentVoiceStoriesScreen(
          repository: _MemoryParentVoiceStoryRepository(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Bajka głosem rodzica'), findsOneWidget);
    expect(find.text('Ręczne nagranie, lokalnie'), findsOneWidget);
    expect(
      find.textContaining('Niczego nie wysyłamy automatycznie.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Przygotuj nową bajkę'));
    await tester.pump();

    expect(find.text('Przygotuj tekst'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    final startButton = find.widgetWithText(
      FilledButton,
      'Rozpocznij nagrywanie',
    );
    expect(startButton, findsOneWidget);
    expect(tester.widget<FilledButton>(startButton).onPressed, isNull);

    await tester.enterText(find.byType(TextField).at(0), 'Leśna wyprawa');
    await tester.enterText(find.byType(TextField).at(1), 'Własny tekst bajki.');
    await tester.pump();
    expect(tester.widget<FilledButton>(startButton).onPressed, isNull);

    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    expect(tester.widget<FilledButton>(startButton).onPressed, isNotNull);
  });
}
