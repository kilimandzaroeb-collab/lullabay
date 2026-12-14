import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/data/models/module_model.dart';
import 'package:lullabay/core/animations/lullabay_animations.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Ekran główny aplikacji Lullabay — poradnik dla rodziców',
      child: Scaffold(
      backgroundColor: LullabayColors.sand,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline, color: LullabayColors.clay),
            tooltip: 'Mój profil',
            onPressed: () => context.push('/profile'),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Nagłówek z animacją
              LullabayAnimations.fadeSlideUp(
                child: Text(
                  'Witaj w Lullabay',
                  style: LullabayTypography.displayLarge.copyWith(color: LullabayColors.clay),
                ),
              ),
              const SizedBox(height: 8),
              LullabayAnimations.fadeSlideUp(
                duration: const Duration(milliseconds: 800),
                child: Text(
                  'Twoja podróż przez ciążę i pierwsze lata dziecka',
                  style: LullabayTypography.bodyMedium.copyWith(color: LullabayColors.charcoal.withOpacity(0.7)),
                ),
              ),
              const SizedBox(height: 48),

              // Sekcja modułów
              Text(
                'Moduły edukacyjne',
                style: LullabayTypography.displayLarge.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: LullabayColors.leaf,
                ),
              ),
              const SizedBox(height: 24),

              // Karty modułów — 6 modułów MVP
              ...mvpModules.asMap().entries.map((entry) {
                final module = entry.value;
                final index = entry.key;
                return Padding(
                  padding: EdgeInsets.only(bottom: index == mvpModules.length - 1 ? 0 : 20),
                  child: LullabayAnimations.fadeSlideUp(
                    duration: Duration(milliseconds: 500 + (index * 100)),
                    child: ModuleCard(module: module),
                  ),
                );
              }).toList(),

              const SizedBox(height: 48),
              // Stopka — delikatna, czytelna
              Center(
                child: Text(
                  'Wiedza oparta na literaturze — nie na przypadkowych artykułach',
                  style: LullabayTypography.labelSmall.copyWith(
                    color: LullabayColors.clay.withOpacity(0.6),
                    fontStyle: FontStyle.italic,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    ));
  }
}

class ModuleCard extends StatelessWidget {
  final Module module;
  const ModuleCard({super.key, required this.module});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {},
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        decoration: BoxDecoration(
          color: LullabayColors.cream,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: LullabayColors.clay.withOpacity(0.08),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            // Miejsce na ilustrację (SVG) — unikalny wygląd
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: LullabayColors.sand,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  module.id.substring(0, 2).toUpperCase(),
                  style: LullabayTypography.displayLarge.copyWith(
                    fontSize: 18,
                    color: LullabayColors.clay,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    module.title,
                    style: LullabayTypography.displayLarge.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: LullabayColors.charcoal,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    module.description,
                    style: LullabayTypography.bodyMedium.copyWith(
                      color: LullabayColors.charcoal.withOpacity(0.6),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: module.topics.map((topic) => Chip(
                      label: Text(
                        topic,
                        style: LullabayTypography.labelSmall.copyWith(
                          color: LullabayColors.leaf,
                        ),
                      ),
                      backgroundColor: LullabayColors.sage.withOpacity(0.3),
                      side: BorderSide.none,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    )).toList(),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_rounded,
              color: LullabayColors.clay,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}
