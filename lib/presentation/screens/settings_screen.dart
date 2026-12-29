import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/presentation/widgets/care_feeding_widget_preferences_section.dart';
import 'package:lullabay/presentation/widgets/gentle_feedback_preferences_section.dart';
import 'package:lullabay/presentation/widgets/night_feeding_preferences_section.dart';
import 'package:lullabay/presentation/widgets/night_summary_preferences_section.dart';
import 'package:lullabay/presentation/widgets/route_back_button.dart';
import 'package:lullabay/presentation/widgets/suggestion_preferences_section.dart';
import 'package:lullabay/presentation/widgets/theme_mode_preferences_section.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);
    final profile = profileAsync.asData?.value;
    final pregnancyContentPaused =
        profileAsync.asData == null ||
        profile?.status.pausesPregnancyContent == true;
    return Scaffold(
      backgroundColor: context.lullabayColors.sand,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const RouteBackButton(fallbackLocation: '/profil'),
        title: Text(
          'Ustawienia',
          style: LullabayTypography.displayLarge.copyWith(
            fontSize: 22,
            color: context.lullabayColors.charcoal,
          ),
        ),
        backgroundColor: context.lullabayColors.sand,
        foregroundColor: context.lullabayColors.clay,
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            Text(
              'Dostosuj wygląd i sposób działania aplikacji. Zmiany zapisują się lokalnie.',
              style: LullabayTypography.bodyMedium.copyWith(
                color: context.lullabayColors.mutedText,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            const _SettingsGroupTitle('Wygląd i tryb nocny'),
            const SizedBox(height: 10),
            const ThemeModePreferencesSection(),
            const SizedBox(height: 12),
            const NightFeedingPreferencesSection(),
            const SizedBox(height: 22),
            const _SettingsGroupTitle('Podpowiedzi i potwierdzenia'),
            const SizedBox(height: 10),
            SuggestionPreferencesSection(
              pregnancyContentPaused: pregnancyContentPaused,
            ),
            const SizedBox(height: 12),
            const GentleFeedbackPreferencesSection(),
            const SizedBox(height: 22),
            const _SettingsGroupTitle('Ekran główny i podsumowania'),
            const SizedBox(height: 10),
            const CareFeedingWidgetPreferencesSection(),
            const SizedBox(height: 12),
            const NightSummaryPreferencesSection(),
          ],
        ),
      ),
    );
  }
}

class _SettingsGroupTitle extends StatelessWidget {
  final String title;

  const _SettingsGroupTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: LullabayTypography.displayLarge.copyWith(
        fontSize: 17,
        color: context.lullabayColors.leaf,
      ),
    );
  }
}
