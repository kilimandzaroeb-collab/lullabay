import 'package:flutter/material.dart';
import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/animations/lullabay_animations.dart';

class ModuleScreen extends StatelessWidget {
  final String moduleId;
  final String title;
  const ModuleScreen({super.key, required this.moduleId, required this.title});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Ekran modułu $title — poradnik edukacyjny Lullabay',
      child: Scaffold(
      backgroundColor: LullabayColors.cream,
      body: CustomScrollView(
        slivers: [
          // Nagłówek z ilustracją i tytułem
          SliverAppBar(
            expandedHeight: 240,
            floating: false,
            pinned: true,
            backgroundColor: LullabayColors.sand,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      LullabayColors.sand,
                      LullabayColors.cream,
                    ],
                  ),
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 100, bottom: 20),
                    child: Column(
                      children: [
                        // Miejsce na ilustrację unikalną (SVG)
                        Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            color: LullabayColors.cream.withOpacity(0.8),
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: [
                              BoxShadow(
                                color: LullabayColors.clay.withOpacity(0.1),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              moduleId.substring(0, 2).toUpperCase(),
                              style: LullabayTypography.displayLarge.copyWith(
                                fontSize: 36,
                                color: LullabayColors.clay,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          title,
                          style: LullabayTypography.displayLarge.copyWith(
                            fontSize: 28,
                            color: LullabayColors.charcoal,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Treść modułu
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sekcja treści — oparta na materiałach literatury
                  LullabayAnimations.fadeSlideUp(
                    child: _ContentSection(
                      subtitle: 'Z literatury',
                      title: 'Ciąża — tydzień po tygodniu',
                      body: 'Każdy etap ciąży to wyjątkowy czas. Na podstawie materiałów z literatury (A Book for Midwives, Ciąża dla bystrzaków, What to Expect When You\'re Expecting) przedstawiamy kluczowe zmiany, które zachodzą w Twoim ciele i w rozwoju dziecka.',
                    ),
                  ),
                  const SizedBox(height: 32),
                  LullabayAnimations.fadeSlideUp(
                    duration: const Duration(milliseconds: 700),
                    child: _ContentSection(
                      subtitle: 'Co robić',
                      title: 'Pierwsze kroki',
                      body: 'Skonsultuj się z lekarzem, zacznij przyjmować kwas foliowy, zadbaj o zdrową dietę i regularną aktywność fizyczną (patrz moduł Zabawy i Żywienie).',
                    ),
                  ),
                  const SizedBox(height: 48),

                  // Sekcja notatek użytkownika
                  LullabayAnimations.fadeSlideUp(
                    duration: const Duration(milliseconds: 900),
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: LullabayColors.sand,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Twoje notatki',
                            style: LullabayTypography.displayLarge.copyWith(
                              fontSize: 20,
                              color: LullabayColors.clay,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Tutaj możesz zapisać swoje myśli, pytania do lekarza, obserwacje. Notatki są zapisywane lokalnie i dostępne offline.',
                            style: LullabayTypography.bodyMedium.copyWith(
                              color: LullabayColors.charcoal.withOpacity(0.7),
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () {},
                            style: ElevatedButton.styleFrom(
                              backgroundColor: LullabayColors.clay,
                              foregroundColor: LullabayColors.cream,
                              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: const Text('Dodaj notatkę'),
                          ),
                          const SizedBox(height: 20),
                          // Przyciski: eksport PDF + następny moduł
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () {},
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(color: LullabayColors.clay, width: 1.5),
                                    foregroundColor: LullabayColors.clay,
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  child: const Text('Eksportuj do PDF'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () {},
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: LullabayColors.leaf,
                                    foregroundColor: LullabayColors.cream,
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  child: const Text('Następny moduł'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ));
  }
}

class _ContentSection extends StatelessWidget {
  final String subtitle;
  final String title;
  final String body;
  const _ContentSection({
    required this.subtitle,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          subtitle.toUpperCase(),
          style: LullabayTypography.labelSmall.copyWith(
            color: LullabayColors.clay,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: LullabayTypography.displayLarge.copyWith(
            fontSize: 26,
            fontWeight: FontWeight.w600,
            color: LullabayColors.charcoal,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          body,
          style: LullabayTypography.bodyMedium.copyWith(
            color: LullabayColors.charcoal.withOpacity(0.8),
            fontSize: 17,
            height: 1.7,
          ),
        ),
      ],
    );
  }
}
