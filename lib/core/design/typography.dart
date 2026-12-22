import 'package:flutter/material.dart';

/// Typography tuned to the compact, native Android mock-up.
/// Colors are inherited from the active Theme so text remains legible in both
/// light and dark modes. Presentation widgets can still override a color via
/// `copyWith` using their semantic palette tokens.
class LullabayTypography {
  static const String fontFamily = 'Roboto';

  static const TextStyle displayLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    height: 1.16,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );

  static const TextStyle labelSmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.35,
  );
}
