import 'package:flutter/material.dart';

/// Legacy light-palette constants used by pure color tests and fixed assets.
/// Presentation widgets should use [BuildContext.lullabayColors] so colors
/// respond to the selected application theme.
class LullabayColors {
  static const Color primary = Color(0xFF3D7A7D);
  static const Color primaryDark = Color(0xFF347477);
  static const Color sand = Color(0xFFF7F6F1);
  static const Color cream = Color(0xFFFFFEFB);
  static const Color charcoal = Color(0xFF273135);
  static const Color text = Color(0xFF273135);
  static const Color mutedText = Color(0xFF505C5F);
  static const Color border = Color(0xFFE5E2D9);
  static const Color peach = Color(0xFFF4DAD2);
  static const Color sage = Color(0xFFC8D8D0);
  static const Color dustyRose = Color(0xFFEFD2CC);
  static const Color midnight = Color(0xFFDDEBF0);
  static const Color butter = Color(0xFFF6E9C9);
  static const Color sky = Color(0xFFDDEAF1);
  static const Color mint = Color(0xFFE1EEE8);
  static const Color clay = primary;
  static const Color leaf = primaryDark;
}

/// Semantic Lullabay colors. Both palettes keep the same warm character while
/// supplying appropriate surfaces, text, borders, and accents for each mode.
@immutable
class LullabayPalette {
  final Color primary;
  final Color primaryDark;
  final Color sand;
  final Color cream;
  final Color charcoal;
  final Color text;
  final Color mutedText;
  final Color border;
  final Color peach;
  final Color sage;
  final Color dustyRose;
  final Color midnight;
  final Color butter;
  final Color sky;
  final Color mint;
  final Color clay;
  final Color leaf;

  const LullabayPalette({
    required this.primary,
    required this.primaryDark,
    required this.sand,
    required this.cream,
    required this.charcoal,
    required this.text,
    required this.mutedText,
    required this.border,
    required this.peach,
    required this.sage,
    required this.dustyRose,
    required this.midnight,
    required this.butter,
    required this.sky,
    required this.mint,
    required this.clay,
    required this.leaf,
  });

  static const light = LullabayPalette(
    primary: Color(0xFF3D7A7D),
    primaryDark: Color(0xFF347477),
    sand: Color(0xFFF7F6F1),
    cream: Color(0xFFFFFEFB),
    charcoal: Color(0xFF273135),
    text: Color(0xFF273135),
    mutedText: Color(0xFF505C5F),
    border: Color(0xFFE5E2D9),
    peach: Color(0xFFF4DAD2),
    sage: Color(0xFFC8D8D0),
    dustyRose: Color(0xFFEFD2CC),
    midnight: Color(0xFFDDEBF0),
    butter: Color(0xFFF6E9C9),
    sky: Color(0xFFDDEAF1),
    mint: Color(0xFFE1EEE8),
    clay: Color(0xFF3D7A7D),
    leaf: Color(0xFF347477),
  );

  static const dark = LullabayPalette(
    primary: Color(0xFF78BFC0),
    primaryDark: Color(0xFF9BD3C5),
    sand: Color(0xFF151C1D),
    cream: Color(0xFF202A2B),
    charcoal: Color(0xFFE7EFED),
    text: Color(0xFFE7EFED),
    mutedText: Color(0xFFB7C4C1),
    border: Color(0xFF3B494A),
    peach: Color(0xFF493833),
    sage: Color(0xFF354840),
    dustyRose: Color(0xFF49383A),
    midnight: Color(0xFF293D45),
    butter: Color(0xFF4A4231),
    sky: Color(0xFF30434B),
    mint: Color(0xFF2F463D),
    clay: Color(0xFF78BFC0),
    leaf: Color(0xFF9BD3C5),
  );
}

extension LullabayColorContext on BuildContext {
  LullabayPalette get lullabayColors =>
      Theme.of(this).brightness == Brightness.dark
          ? LullabayPalette.dark
          : LullabayPalette.light;
}
