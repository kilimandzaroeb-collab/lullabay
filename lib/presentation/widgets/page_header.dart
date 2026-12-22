import 'package:flutter/material.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';

/// Shared illustrated header for feature screens.
/// Keeps title sizing, spacing, surface and watercolor artwork consistent.
class LullabayPageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String illustration;
  final String? eyebrow;
  final IconData fallbackIcon;

  const LullabayPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.illustration,
    this.eyebrow,
    this.fallbackIcon = Icons.spa_outlined,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final imageSize = constraints.maxWidth < 340 ? 72.0 : 88.0;
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                context.lullabayColors.cream,
                context.lullabayColors.mint.withOpacity(0.58),
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: context.lullabayColors.sage.withOpacity(0.45)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (eyebrow != null) ...[
                      Text(
                        eyebrow!.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LullabayTypography.labelSmall.copyWith(
                          color: context.lullabayColors.leaf,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 5),
                    ],
                    Text(
                      title,
                      style: LullabayTypography.displayLarge.copyWith(
                        fontSize: 23,
                        height: 1.12,
                        color: context.lullabayColors.charcoal,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: LullabayTypography.bodyMedium.copyWith(
                        fontSize: 12.5,
                        height: 1.4,
                        color: context.lullabayColors.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: imageSize,
                height: imageSize,
                decoration: BoxDecoration(
                  color: context.lullabayColors.butter.withOpacity(0.42),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: ClipOval(
                  child: Image.asset(
                    illustration,
                    width: imageSize,
                    height: imageSize,
                    fit: BoxFit.cover,
                    cacheWidth: (imageSize * 3).round(),
                    excludeFromSemantics: true,
                    errorBuilder: (context, error, stackTrace) => Center(
                      child: Icon(
                        fallbackIcon,
                        size: 34,
                        color: context.lullabayColors.leaf,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
