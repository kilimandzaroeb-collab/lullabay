import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/illustrations.dart';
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
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(16),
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
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: context.lullabayColors.mint.withOpacity(0.65),
                borderRadius: BorderRadius.circular(18),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset(
                LullabayIllustrations.forModule(module.id),
                fit: BoxFit.contain,
                cacheWidth: 216,
                excludeFromSemantics: true,
                errorBuilder: (context, error, stackTrace) => Center(
                  child: Icon(
                    Icons.menu_book_outlined,
                    color: context.lullabayColors.leaf,
                    size: 30,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    module.title,
                    style: LullabayTypography.displayLarge.copyWith(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: context.lullabayColors.charcoal,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    module.description,
                    style: LullabayTypography.bodyMedium.copyWith(
                      color: context.lullabayColors.mutedText,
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
                                  color: context.lullabayColors.leaf,
                                ),
                              ),
                              backgroundColor:
                                  context.lullabayColors.sage.withOpacity(0.3),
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
            Icon(
              Icons.arrow_forward_rounded,
              color: context.lullabayColors.clay,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}
