import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/data/models/module_model.dart';

/// Karta modułu w katalogu Wiedza — prowadzi do ekranu modułu.
class ModuleCard extends StatelessWidget {
  final Module module;
  const ModuleCard({super.key, required this.module});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.push('/module/${module.id}'),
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
                    children: module.topics
                        .map((topic) => Chip(
                              label: Text(
                                topic,
                                style: LullabayTypography.labelSmall.copyWith(
                                  color: LullabayColors.leaf,
                                ),
                              ),
                              backgroundColor:
                                  LullabayColors.sage.withOpacity(0.3),
                              side: BorderSide.none,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ))
                        .toList(),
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
