import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/presentation/widgets/profile_form.dart';

void main() {
  testWidgets('wiedza ogólna zapisuje się bez roli i dat', (tester) async {
    UserProfile? savedProfile;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ProfileForm(
              submitLabel: 'Zapisz profil',
              onSave: (profile) async {
                savedProfile = profile;
              },
            ),
          ),
        ),
      ),
    );

    await tester.ensureVisible(find.text('Tylko szukam wiedzy'));
    await tester.tap(find.text('Tylko szukam wiedzy'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Zapisz profil'));
    await tester.tap(find.text('Zapisz profil'));
    await tester.pumpAndSettle();

    expect(savedProfile, isNotNull);
    expect(savedProfile!.status, ProfileStatus.knowledge);
    expect(savedProfile!.role, isNull);
    expect(savedProfile!.dueDate, isNull);
    expect(savedProfile!.birthDate, isNull);
  });

  testWidgets('planowanie wymaga roli, ale nie wymaga daty', (tester) async {
    UserProfile? savedProfile;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ProfileForm(
              submitLabel: 'Zapisz profil',
              onSave: (profile) async {
                savedProfile = profile;
              },
            ),
          ),
        ),
      ),
    );

    await tester.ensureVisible(find.text('Planuję dziecko'));
    await tester.tap(find.text('Planuję dziecko'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Planuję ciążę'));
    await tester.tap(find.text('Planuję ciążę'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Zapisz profil'));
    await tester.tap(find.text('Zapisz profil'));
    await tester.pumpAndSettle();

    expect(savedProfile, isNotNull);
    expect(savedProfile!.status, ProfileStatus.planning);
    expect(savedProfile!.role, ProfileRole.planningPerson);
    expect(savedProfile!.dueDate, isNull);
    expect(savedProfile!.birthDate, isNull);
  });

  testWidgets('ciąża wymaga roli i przewidywanego terminu porodu', (
    tester,
  ) async {
    UserProfile? savedProfile;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ProfileForm(
              submitLabel: 'Zapisz profil',
              onSave: (profile) async {
                savedProfile = profile;
              },
            ),
          ),
        ),
      ),
    );

    await tester.ensureVisible(find.text('Zapisz profil'));
    await tester.tap(find.text('Zapisz profil'));
    await tester.pumpAndSettle();

    expect(savedProfile, isNull);
    expect(
      find.text('Wybierz rolę lub „Wolę nie określać”.'),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Wolę nie określać'));
    await tester.tap(find.text('Wolę nie określać'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Zapisz profil'));
    await tester.tap(find.text('Zapisz profil'));
    await tester.pumpAndSettle();

    expect(savedProfile, isNull);
    expect(
      find.text('Wybierz przewidywany termin porodu, aby kontynuować.'),
      findsOneWidget,
    );
  });

  testWidgets('błędne i ujemne pomiary blokują zapis oraz pokazują błędy', (
    tester,
  ) async {
    UserProfile? savedProfile;
    final now = DateTime.now();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ProfileForm(
              initialProfile: UserProfile(
                status: ProfileStatus.pregnancy,
                role: ProfileRole.pregnantPerson,
                dueDate: now.add(const Duration(days: 30)),
                updatedAt: now,
              ),
              submitLabel: 'Zapisz profil',
              onSave: (profile) async {
                savedProfile = profile;
              },
            ),
          ),
        ),
      ),
    );

    final fields = find.byType(TextField);
    await tester.ensureVisible(fields.first);
    await tester.enterText(fields.at(0), '-1');
    await tester.enterText(fields.at(1), 'Infinity');
    await tester.ensureVisible(find.text('Zapisz profil'));
    await tester.tap(find.text('Zapisz profil'));
    await tester.pumpAndSettle();

    expect(savedProfile, isNull);
    expect(find.text('Wzrost nie może być ujemny.'), findsOneWidget);
    expect(
      find.text('Waga: wpisz poprawną, skończoną liczbę.'),
      findsOneWidget,
    );
  });

  testWidgets('przeterminowany termin porodu można otworzyć i zmienić', (
    tester,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final overdueDate = today.subtract(const Duration(days: 14));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ProfileForm(
              initialProfile: UserProfile(
                status: ProfileStatus.pregnancy,
                role: ProfileRole.pregnantPerson,
                dueDate: overdueDate,
                updatedAt: today,
              ),
              submitLabel: 'Zapisz profil',
              onSave: (_) async {},
            ),
          ),
        ),
      ),
    );

    final dateIcon = find.byIcon(Icons.event).first;
    await tester.ensureVisible(dateIcon);
    await tester.tap(dateIcon);
    await tester.pumpAndSettle();

    expect(find.byType(CalendarDatePicker), findsOneWidget);
  });
}
