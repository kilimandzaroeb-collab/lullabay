import 'package:flutter/material.dart';

import 'package:lullabay/core/animations/lullabay_animations.dart';
import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/data/models/module_model.dart';
import 'package:lullabay/presentation/widgets/module_card.dart';

/// Katalog „Wiedza" (plan, sekcja 7) — pełny katalog sprawdzonych treści.
///
/// Na razie: 6 modułów MVP z prostym wyszukiwaniem po tytule.
/// Pełna wyszukiwarka artykułów z filtrami — w kolejnym etapie.
class KnowledgeScreen extends StatefulWidget {
  const KnowledgeScreen({super.key});

  @override
  State<KnowledgeScreen> createState() => _KnowledgeScreenState();
}

class _KnowledgeScreenState extends State<KnowledgeScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final modules = query.isEmpty
        ? mvpModules
        : mvpModules
            .where((m) =>
                m.title.toLowerCase().contains(query) ||
                m.description.toLowerCase().contains(query))
            .toList();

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
                  'Wiedza',
                  style: LullabayTypography.displayLarge.copyWith(
                    color: LullabayColors.clay,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              LullabayAnimations.fadeSlideUp(
                duration: const Duration(milliseconds: 800),
                child: Text(
                  'Pełny katalog sprawdzonych treści — oparty na literaturze, '
                  'nie na przypadkowych artykułach.',
                  style: LullabayTypography.bodyMedium.copyWith(
                    color: LullabayColors.charcoal.withOpacity(0.7),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              LullabayAnimations.fadeSlideUp(
                duration: const Duration(milliseconds: 900),
                child: TextField(
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: 'Szukaj modułu…',
                    prefixIcon: const Icon(
                      Icons.search,
                      color: LullabayColors.clay,
                    ),
                    filled: true,
                    fillColor: LullabayColors.cream,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: LullabayColors.clay.withOpacity(0.3),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              if (modules.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.search_off,
                          color: LullabayColors.clay,
                          size: 40,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Brak wyników dla „$_query"',
                          style: LullabayTypography.bodyMedium.copyWith(
                            color: LullabayColors.charcoal,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Spróbuj innego hasła lub przejrzyj moduły poniżej.',
                          style: LullabayTypography.labelSmall.copyWith(
                            color: LullabayColors.charcoal.withOpacity(0.6),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...modules.asMap().entries.map((entry) {
                  final module = entry.value;
                  final index = entry.key;
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: index == modules.length - 1 ? 0 : 20,
                    ),
                    child: LullabayAnimations.fadeSlideUp(
                      duration: Duration(milliseconds: 500 + (index * 100)),
                      child: ModuleCard(module: module),
                    ),
                  );
                }),
              const SizedBox(height: 32),
              Center(
                child: Text(
                  'Wyszukiwarka artykułów z filtrami — w budowie.',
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
    );
  }
}
