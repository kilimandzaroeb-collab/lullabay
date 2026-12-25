import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lullabay/core/design/app_theme.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/data/repositories/user_profile_repository.dart';
import 'package:lullabay/presentation/screens/onboarding_screen.dart';

class _FakeUserProfileRepository extends UserProfileRepository {
  UserProfile? savedProfile;
  int saveCalls = 0;

  @override
  Future<UserProfile?> getProfile() async => null;

  @override
  Future<void> saveProfile(UserProfile profile) async {
    saveCalls++;
    savedProfile = profile;
  }
}

GoRouter _router() => GoRouter(
  initialLocation: '/onboarding',
  routes: [
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/',
      builder: (context, state) =>
          const Scaffold(body: Center(child: Text('Start aplikacji'))),
    ),
  ],
);

Future<void> _pumpOnboarding(
  WidgetTester tester,
  _FakeUserProfileRepository repository,
  GoRouter router,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        userProfileRepositoryProvider.overrideWith((ref) => repository),
      ],
      child: MaterialApp.router(
        theme: buildLullabayTheme(dark: false),
        routerConfig: router,
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets(
    'quick preset saves only topics and starts general-knowledge mode',
    (tester) async {
      final repository = _FakeUserProfileRepository();
      final router = _router();
      addTearDown(router.dispose);

      await _pumpOnboarding(tester, repository, router);

      final preset = find.widgetWithText(ChoiceChip, 'Codzienna opieka');
      await tester.ensureVisible(preset);
      await tester.tap(preset);
      await tester.pump();

      final quickStart = find.text('Rozpocznij z tym zestawem');
      await tester.ensureVisible(quickStart);
      await tester.tap(quickStart);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final profile = repository.savedProfile;
      expect(repository.saveCalls, 1);
      expect(profile, isNotNull);
      expect(profile!.status, ProfileStatus.knowledge);
      expect(profile.gender, isNull);
      expect(profile.role, isNull);
      expect(profile.dueDate, isNull);
      expect(profile.birthDate, isNull);
      expect(profile.babyLengthCm, isNull);
      expect(profile.babyWeightG, isNull);
      expect(profile.interests, [
        'Sen dziecka',
        'Karmienie piersią',
        'Żywienie',
      ]);
      expect(find.text('Start aplikacji'), findsOneWidget);
    },
  );

  testWidgets('quick preset is optional and keeps the full flow available', (
    tester,
  ) async {
    final repository = _FakeUserProfileRepository();
    final router = _router();
    addTearDown(router.dispose);

    await _pumpOnboarding(tester, repository, router);

    final preset = find.widgetWithText(ChoiceChip, 'Rozwój i zabawa');
    await tester.ensureVisible(preset);
    await tester.tap(preset);
    await tester.pump();

    final fullFlow = find.text('Dopasuj krok po kroku');
    await tester.ensureVisible(fullFlow);
    await tester.tap(fullFlow);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Krok 2 z 5'), findsOneWidget);
    expect(find.text('Wybierz etap,\nna którym jesteś'), findsOneWidget);
    expect(repository.saveCalls, 0);

    final generalKnowledge = find.text('Tylko szukam wiedzy');
    await tester.ensureVisible(generalKnowledge);
    await tester.tap(generalKnowledge);
    await tester.pump(const Duration(milliseconds: 250));

    var next = find.text('Dalej');
    await tester.ensureVisible(next);
    await tester.tap(next);
    await tester.pump(const Duration(milliseconds: 250));
    next = find.text('Dalej');
    await tester.ensureVisible(next);
    await tester.tap(next);
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Co Cię interesuje?'), findsOneWidget);
    expect(
      tester
          .widget<FilterChip>(find.widgetWithText(FilterChip, 'Rozwój dziecka'))
          .selected,
      isTrue,
    );
    expect(
      tester
          .widget<FilterChip>(
            find.widgetWithText(FilterChip, 'Zabawy i Montessori'),
          )
          .selected,
      isTrue,
    );
  });
}
