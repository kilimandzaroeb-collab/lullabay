import 'package:flutter/material.dart';

import 'package:lullabay/core/animations/lullabay_animations.dart';
import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';

/// Kalendarz i przypomnienia (plan, sekcja 9).
///
/// Na razie: stan pusty z wyjaśnieniem. Dodawanie wydarzeń
/// i przypomnienia lokalne — w kolejnym etapie.
class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LullabayColors.sand,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LullabayAnimations.fadeSlideUp(
                child: Text(
                  'Kalendarz',
                  style: LullabayTypography.displayLarge.copyWith(
                    color: LullabayColors.clay,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              LullabayAnimations.fadeSlideUp(
                duration: const Duration(milliseconds: 800),
                child: Text(
                  'Wydarzenia i przypomnienia — wizyty, badania, własne zadania.',
                  style: LullabayTypography.bodyMedium.copyWith(
                    color: LullabayColors.charcoal.withOpacity(0.7),
                  ),
                ),
              ),
              const SizedBox(height: 36),
              LullabayAnimations.fadeSlideUp(
                duration: const Duration(milliseconds: 900),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: LullabayColors.cream,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        color: LullabayColors.clay,
                        size: 48,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Nie masz jeszcze wydarzeń',
                        style: LullabayTypography.displayLarge.copyWith(
                          fontSize: 20,
                          color: LullabayColors.charcoal,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Dodaj pierwsze przypomnienie, np. wizytę u lekarza '
                        'albo badanie. Kalendarz z powiadomieniami '
                        'pojawi się w kolejnym etapie.',
                        style: LullabayTypography.bodyMedium.copyWith(
                          color: LullabayColors.charcoal.withOpacity(0.7),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Dodawanie wydarzeń — w kolejnym etapie.',
                                ),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: LullabayColors.clay,
                            foregroundColor: LullabayColors.cream,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text('Dodaj wydarzenie'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
