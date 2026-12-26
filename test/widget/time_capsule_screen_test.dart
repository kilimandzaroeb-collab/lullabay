import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/models/time_capsule_letter.dart';
import 'package:lullabay/data/repositories/time_capsule_letter_repository.dart';
import 'package:lullabay/data/services/calendar_notification_service.dart';
import 'package:lullabay/presentation/screens/time_capsule_screen.dart';

class _MemoryTimeCapsuleRepository extends TimeCapsuleLetterRepository {
  _MemoryTimeCapsuleRepository([List<TimeCapsuleLetter>? letters])
    : letters = letters ?? [],
      super(rootPathProvider: _unusedRootPath);

  static Future<String> _unusedRootPath() async => '/unused-in-widget-test';

  List<TimeCapsuleLetter> letters;

  @override
  bool get isSupported => true;

  @override
  Future<List<TimeCapsuleLetter>> list() async => [...letters];

  @override
  Future<void> add(TimeCapsuleLetter letter) async {
    letters = [...letters, letter];
  }

  @override
  Future<void> update(TimeCapsuleLetter letter) async {
    letters = letters
        .map((entry) => entry.id == letter.id ? letter : entry)
        .toList();
  }

  @override
  Future<void> delete(String id) async {
    letters = letters.where((entry) => entry.id != id).toList();
  }
}

class _NoopCalendarNotificationService extends CalendarNotificationService {
  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<bool> synchronizeTimeCapsuleReminder({
    required String letterId,
    required DateTime readAt,
    required bool enabled,
  }) async => enabled && readAt.isAfter(DateTime.now());

  @override
  Future<void> cancelTimeCapsuleReminder(String letterId) async {}
}

void main() {
  testWidgets('explains local-only storage and gates save on title and body', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: TimeCapsuleScreen(
            repository: _MemoryTimeCapsuleRepository(),
            notificationService: _NoopCalendarNotificationService(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Skrzynka czasu'), findsOneWidget);
    expect(find.textContaining('nie wysyłamy listu'), findsOneWidget);
    expect(find.textContaining('gwarancji'), findsOneWidget);

    await tester.tap(find.text('Napisz nowy list'));
    await tester.pump();

    expect(find.text('Napisz list do przyszłości'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(3));
    final saveButton = find.widgetWithText(FilledButton, 'Zapisz list');
    expect(tester.widget<FilledButton>(saveButton).onPressed, isNull);

    await tester.enterText(find.byType(TextField).at(0), 'Do przyszłości');
    await tester.enterText(
      find.byType(TextField).at(2),
      'Pamiętaj o odpoczynku.',
    );
    await tester.pump();

    expect(tester.widget<FilledButton>(saveButton).onPressed, isNotNull);
    expect(find.text('Za rok'), findsOneWidget);
    expect(find.text('Za 5 lat'), findsOneWidget);
    expect(find.text('Za 18 lat'), findsOneWidget);
  });

  testWidgets(
    'shows a local letter preview row without exposing it in a reminder',
    (tester) async {
      final now = DateTime.now();
      final letter = TimeCapsuleLetter(
        id: 'letter_widget',
        title: 'Notatka do przyszłości',
        body: 'Pamiętaj, że możesz odpocząć.',
        recipientLabel: 'Ja za rok',
        createdAt: now,
        readAt: DateTime(now.year + 1, now.month, now.day, 9),
        reminderEnabled: false,
      );
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: TimeCapsuleScreen(
              repository: _MemoryTimeCapsuleRepository([letter]),
              notificationService: _NoopCalendarNotificationService(),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Notatka do przyszłości'), findsOneWidget);
      expect(
        find.textContaining('Etykieta adresata: Ja za rok'),
        findsOneWidget,
      );
      expect(find.text('Edytuj'), findsOneWidget);
      expect(find.text('Podgląd'), findsOneWidget);
      expect(find.text('Eksportuj'), findsOneWidget);
    },
  );

  testWidgets('edits a saved letter on this device', (tester) async {
    final now = DateTime.now();
    final letter = TimeCapsuleLetter(
      id: 'letter_edit',
      title: 'Pierwotny tytuł',
      body: 'Pierwotna treść.',
      createdAt: now,
      readAt: DateTime(now.year + 1, now.month, now.day, 9),
    );
    final repository = _MemoryTimeCapsuleRepository([letter]);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: TimeCapsuleScreen(
            repository: repository,
            notificationService: _NoopCalendarNotificationService(),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Edytuj'));
    await tester.pump();
    expect(find.text('Edytuj list do przyszłości'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Zmieniony tytuł');
    await tester.enterText(find.byType(TextField).at(2), 'Zmieniona treść.');
    await tester.pump();
    await tester.tap(find.text('Zapisz zmiany'));
    await tester.pumpAndSettle();

    expect(repository.letters.single.id, 'letter_edit');
    expect(repository.letters.single.title, 'Zmieniony tytuł');
    expect(repository.letters.single.body, 'Zmieniona treść.');
    expect(find.text('Zmieniony tytuł'), findsOneWidget);
  });

  testWidgets('requires confirmation before deleting a saved letter', (
    tester,
  ) async {
    final now = DateTime.now();
    final letter = TimeCapsuleLetter(
      id: 'letter_delete',
      title: 'Do usunięcia',
      body: 'Treść listu.',
      createdAt: now,
      readAt: DateTime(now.year + 1, now.month, now.day, 9),
    );
    final repository = _MemoryTimeCapsuleRepository([letter]);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: TimeCapsuleScreen(
            repository: repository,
            notificationService: _NoopCalendarNotificationService(),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('Usuń list'));
    await tester.pumpAndSettle();
    expect(find.text('Usunąć list?'), findsOneWidget);
    expect(repository.letters, hasLength(1));

    await tester.tap(find.text('Usuń list'));
    await tester.pumpAndSettle();
    expect(repository.letters, isEmpty);
    expect(find.text('Do usunięcia'), findsNothing);
  });
}
