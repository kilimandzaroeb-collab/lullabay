import 'package:flutter/material.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';

/// Renderuje wyłącznie sekcje i informacje przekazane w lokalnym materiale.
/// Puste pola pomija, dzięki czemu starsze pliki JSON nadal działają.
class StageContentSections extends StatelessWidget {
  final String content;
  final List<String> bodyChanges;
  final List<String> curiosities;
  final List<String> tips;

  const StageContentSections({
    super.key,
    this.content = '',
    this.bodyChanges = const <String>[],
    this.curiosities = const <String>[],
    this.tips = const <String>[],
  });

  @override
  Widget build(BuildContext context) {
    final sections = <Widget>[];

    void addSection(Widget section) {
      if (sections.isNotEmpty) sections.add(const SizedBox(height: 16));
      sections.add(section);
    }

    if (content.trim().isNotEmpty) {
      addSection(
        Text(
          content,
          style: LullabayTypography.bodyMedium.copyWith(
            color: LullabayColors.charcoal.withOpacity(0.82),
            height: 1.6,
          ),
        ),
      );
    }
    if (bodyChanges.isNotEmpty) {
      addSection(
        _StageBulletSection(
          title: 'Zmiany w ciele i samopoczuciu',
          icon: Icons.favorite_border,
          items: bodyChanges,
        ),
      );
    }
    if (curiosities.isNotEmpty) {
      addSection(
        _StageBulletSection(
          title: 'Ciekawostki z materiałów',
          icon: Icons.lightbulb_outline,
          items: curiosities,
        ),
      );
    }
    if (tips.isNotEmpty) {
      addSection(
        _StageBulletSection(
          title: 'Wskazówki z materiałów',
          icon: Icons.tips_and_updates_outlined,
          items: tips,
        ),
      );
    }

    if (sections.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: sections,
    );
  }
}

class _StageBulletSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<String> items;

  const _StageBulletSection({
    required this.title,
    required this.icon,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 19, color: LullabayColors.clay),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: LullabayTypography.bodyMedium.copyWith(
                  color: LullabayColors.charcoal,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final item in items)
          if (item.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8, left: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: const BoxDecoration(
                        color: LullabayColors.leaf,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item,
                      style: LullabayTypography.bodyMedium.copyWith(
                        color: LullabayColors.charcoal.withOpacity(0.82),
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}
