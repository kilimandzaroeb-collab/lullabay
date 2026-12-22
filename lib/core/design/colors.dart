import 'package:flutter/material.dart';

/// Lullabay's warm, low-contrast palette from the mobile mock-up.
class LullabayColors {
  /// Darkened teal keeps cream CTA labels above WCAG AA for normal text.
  static const Color primary = Color(0xFF3D7A7D);
  static const Color primaryDark = Color(0xFF347477);
  static const Color sand = Color(0xFFF7F6F1);
  static const Color cream = Color(0xFFFFFEFB);
  static const Color charcoal = Color(0xFF273135);
  static const Color text = Color(0xFF273135);

  /// Secondary text color with at least 4.5:1 contrast on the app's light
  /// neutral and pastel surfaces, including sage and mint.
  static const Color mutedText = Color(0xFF505C5F);
  static const Color border = Color(0xFFE5E2D9);
  static const Color peach = Color(0xFFF4DAD2);
  static const Color sage = Color(0xFFC8D8D0);
  static const Color dustyRose = Color(0xFFEFD2CC);
  // Pale blue accent retained from the mock-up; this is not a dark-theme token.
  static const Color midnight = Color(0xFFDDEBF0);
  static const Color butter = Color(0xFFF6E9C9);
  static const Color sky = Color(0xFFDDEAF1);
  static const Color mint = Color(0xFFE1EEE8);

  // Kept as semantic aliases so existing screens share the refreshed palette.
  static const Color clay = primary;
  static const Color leaf = primaryDark;
}
