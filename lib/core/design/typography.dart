import 'package:flutter/material.dart';

import 'colors.dart';

/// Typography tuned to the compact, native Android mock-up.
/// Roboto is the system face on Android and keeps labels crisp at small sizes.
class LullabayTypography {
  static const String fontFamily = 'Roboto';

  static const TextStyle displayLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    height: 1.16,
    color: LullabayColors.text,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: LullabayColors.text,
  );

  static const TextStyle labelSmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.35,
    color: LullabayColors.primary,
  );
}
