import 'package:flutter/material.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/data/models/pregnancy_size_comparison.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/domain/use_cases/pregnancy_calculator.dart';

/// Karta etapu — aktualny status płodu/dziecka na podstawie profilu.
///
/// Używana w zakładce Profil i w pełnym widoku „Etap"; dashboard ma osobną,
/// kompaktową kartę. Pokazuje: tydzień/dzień ciąży lub wiek dziecka, termin
/// porodu / datę urodzenia oraz pasek postępu etapu.
class StageSummaryCard extends StatelessWidget {
  final UserProfile? profile;

  /// Opcjonalne porównanie wielkości. Żadne z obecnych wywołań widgetu nie
  /// włącza go; trzeba jawnie podać `true`, jeśli zostanie dodane do UI.
  final bool showPregnancySizeComparison;

  /// Wywoływane po dotknięciu karty (np. przejście do widoku etapu).
  final VoidCallback? onTap;

  const StageSummaryCard({
    super.key,
    required this.profile,
    this.showPregnancySizeComparison = false,
    this.onTap,
  });

  static String formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

  @override
  Widget build(BuildContext context) {
    final String big;
    final String sub;
    final double? progress;
    PregnancySizeComparison? sizeComparison;

    if (profile?.status == ProfileStatus.pregnancy) {
      final dueDate = profile!.dueDate;
      if (dueDate == null) {
        big = 'Ciąża';
        sub = 'Termin porodu możesz dodać w profilu.';
        progress = null;
      } else {
        final info = PregnancyCalculator.fromDueDate(dueDate);
        if (showPregnancySizeComparison) {
          sizeComparison = PregnancySizeComparison.forWeek(info.week);
        }
        big = info.weekDayLabel;
        sub = info.overdue
            ? 'Termin porodu: ${formatDate(info.dueDate)} • po terminie'
            : 'Termin porodu: ${formatDate(info.dueDate)} • za ${info.daysUntilDue} dni';
        progress = (info.week / 40).clamp(0.0, 1.0).toDouble();
      }
    } else if (profile?.status == ProfileStatus.baby) {
      final birthDate = profile!.birthDate;
      if (birthDate == null) {
        big = 'Dziecko';
        sub = 'Datę urodzenia możesz dodać w profilu.';
        progress = null;
      } else {
        final age = PregnancyCalculator.fromBirthDate(birthDate);
        big = age.label;
        sub = 'Urodzone: ${formatDate(birthDate)}';
        progress = (age.months / 12).clamp(0.0, 1.0).toDouble();
      }
    } else if (profile?.status == ProfileStatus.planning) {
      big = 'Planowanie';
      sub = 'Przygotowania do dziecka';
      progress = 0.0;
    } else if (profile?.status == ProfileStatus.knowledge) {
      big = 'Wiedza ogólna';
      sub = 'Odkrywaj tematy w swoim tempie';
      progress = null;
    } else if (profile?.status == ProfileStatus.paused) {
      big = 'Treści wstrzymane';
      sub = 'Możesz zmienić ustawienia etapu w profilu.';
      progress = null;
    } else {
      big = 'Uzupełnij profil';
      sub = 'Wybierz etap lub przeglądaj wiedzę ogólną.';
      progress = null;
    }

    final card = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.lullabayColors.sage.withOpacity(0.38)),
        boxShadow: [
          BoxShadow(
            color: context.lullabayColors.charcoal.withOpacity(0.035),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            profile?.status.isGeneralMode == true
                ? 'Twoja przestrzeń'
                : 'Twój etap',
            style: LullabayTypography.labelSmall.copyWith(
              color: context.lullabayColors.clay,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            big,
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 28,
              color: context.lullabayColors.charcoal,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            sub,
            style: LullabayTypography.bodyMedium.copyWith(
              color: context.lullabayColors.mutedText,
            ),
          ),
          if (sizeComparison != null) ...[
            const SizedBox(height: 14),
            _PregnancySizeComparisonView(comparison: sizeComparison!),
          ],
          if (progress != null) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: context.lullabayColors.sage.withOpacity(0.3),
                valueColor: AlwaysStoppedAnimation(context.lullabayColors.leaf),
              ),
            ),
          ],
          if (onTap != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  profile?.status.isGeneralMode == true
                      ? 'Otwórz katalog wiedzy'
                      : 'Zobacz pełny widok etapu',
                  style: LullabayTypography.labelSmall.copyWith(
                    color: context.lullabayColors.leaf,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.arrow_forward,
                  size: 16,
                  color: context.lullabayColors.leaf,
                ),
              ],
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return card;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: card,
    );
  }
}

class _PregnancySizeComparisonView extends StatelessWidget {
  final PregnancySizeComparison comparison;

  const _PregnancySizeComparisonView({required this.comparison});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.lullabayColors.sage.withOpacity(0.2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Text(comparison.emoji, style: const TextStyle(fontSize: 34)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Orientacyjnie: wielkość jak',
                  style: LullabayTypography.labelSmall.copyWith(
                    color: context.lullabayColors.mutedText,
                  ),
                ),
                Text(
                  comparison.item,
                  style: LullabayTypography.bodyMedium.copyWith(
                    color: context.lullabayColors.charcoal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'To obrazowe porównanie, nie pomiar medyczny.',
                  style: LullabayTypography.labelSmall.copyWith(
                    color: context.lullabayColors.mutedText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
