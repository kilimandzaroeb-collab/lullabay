import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/core/design/app_theme.dart';
import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/presentation/widgets/profile_form.dart';

void main() {
  group('Dostępność — kontrast i rzeczywisty rozmiar kontrolki', () {
    test('kolory tekstu spełniają WCAG AA na jasnych powierzchniach', () {
      expect(_contrastRatio(LullabayColors.cream, LullabayColors.primary),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(LullabayColors.sand, LullabayColors.primary),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(LullabayColors.cream, LullabayColors.primaryDark),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(LullabayColors.sand, LullabayColors.primaryDark),
          greaterThanOrEqualTo(4.5));

      for (final surface in [
        LullabayColors.sand,
        LullabayColors.cream,
        LullabayColors.sage,
        LullabayColors.dustyRose,
        LullabayColors.peach,
        LullabayColors.butter,
        LullabayColors.sky,
        LullabayColors.midnight,
        LullabayColors.mint,
      ]) {
        expect(
          _contrastRatio(LullabayColors.mutedText, surface),
          greaterThanOrEqualTo(4.5),
          reason: 'Tekst pomocniczy musi być czytelny na $surface.',
        );
      }
    });

    test('ciemna paleta zachowuje kontrast tekstu i odrębny motyw', () {
      final palette = LullabayPalette.dark;
      final theme = buildLullabayTheme(dark: true);

      expect(theme.brightness, Brightness.dark);
      expect(palette.sand, isNot(LullabayPalette.light.sand));
      expect(
        _contrastRatio(palette.text, palette.cream),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(palette.mutedText, palette.sand),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(theme.colorScheme.onPrimary, theme.colorScheme.primary),
        greaterThanOrEqualTo(4.5),
      );
      expect(LullabayColors.midnight, const Color(0xFFDDEBF0));
    });

    testWidgets('przycisk zapisu profilu ma co najmniej 48x48 dp',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ProfileForm(
                initialProfile: UserProfile(
                  status: ProfileStatus.knowledge,
                  updatedAt: DateTime(2026),
                ),
                submitLabel: 'Zapisz profil',
                onSave: (_) async {},
              ),
            ),
          ),
        ),
      );

      final saveButton = find.widgetWithText(ElevatedButton, 'Zapisz profil');
      await tester.ensureVisible(saveButton);
      final size = tester.getSize(saveButton);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    });
  });
}

// WCAG 2.x relative luminance and contrast ratio for opaque colors.
double _contrastRatio(Color foreground, Color background) {
  final lighter = foreground.computeLuminance() > background.computeLuminance()
      ? foreground.computeLuminance()
      : background.computeLuminance();
  final darker = foreground.computeLuminance() > background.computeLuminance()
      ? background.computeLuminance()
      : foreground.computeLuminance();
  return (lighter + 0.05) / (darker + 0.05);
}
