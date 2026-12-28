import 'package:flutter/material.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';

/// Warns that readable calendar records are available in read-only mode until
/// the user explicitly chooses to preserve them and repair the stored JSON.
class CalendarCorruptionNotice extends StatelessWidget {
  final bool documentUnreadable;
  final int invalidRecordCount;
  final VoidCallback onRepair;

  const CalendarCorruptionNotice({
    super.key,
    required this.documentUnreadable,
    required this.invalidRecordCount,
    required this.onRepair,
  });

  @override
  Widget build(BuildContext context) {
    final detail = documentUnreadable
        ? 'Nie udało się odczytać całego zapisu. Kalendarz jest tylko do odczytu.'
        : 'Nieczytelne rekordy: $invalidRecordCount. Poprawne wydarzenia '
            'zachowaliśmy, a zmiany są wstrzymane do czasu naprawy.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.lullabayColors.butter,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.lullabayColors.dustyRose),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.warning_amber_rounded, color: context.lullabayColors.leaf),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Wykryliśmy uszkodzone dane kalendarza',
                  style: LullabayTypography.bodyMedium.copyWith(
                    color: context.lullabayColors.charcoal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            detail,
            style: LullabayTypography.labelSmall.copyWith(
              color: context.lullabayColors.mutedText,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: onRepair,
            icon: const Icon(Icons.build_outlined),
            label: const Text('Zachowaj wydarzenia i napraw kalendarz'),
          ),
        ],
      ),
    );
  }
}
