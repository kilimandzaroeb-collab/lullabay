import 'package:flutter/material.dart';

@immutable
class NightFeedingTheme extends ThemeExtension<NightFeedingTheme> {
  final bool active;

  const NightFeedingTheme({required this.active});

  static bool activeOf(BuildContext context) =>
      Theme.of(context).extension<NightFeedingTheme>()?.active ?? false;

  @override
  NightFeedingTheme copyWith({bool? active}) =>
      NightFeedingTheme(active: active ?? this.active);

  @override
  NightFeedingTheme lerp(covariant NightFeedingTheme? other, double t) =>
      NightFeedingTheme(active: t < 0.5 ? active : other?.active ?? active);
}
