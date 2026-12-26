import 'package:flutter/material.dart';

/// Animacje dla aplikacji Lullabay — płynne, naturalne, ciepłe.
class LullabayAnimations {
  static bool _animationsDisabled(BuildContext context) =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  /// Subtelne wejście z dołu (fade + slide up).
  static Widget fadeSlideUp({
    required Widget child,
    Duration duration = const Duration(milliseconds: 600),
  }) => Builder(
    builder: (context) {
      if (_animationsDisabled(context)) return child;
      return AnimatedOpacity(
        opacity: 1,
        duration: duration,
        child: TweenAnimationBuilder<Offset>(
          tween: Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero),
          duration: duration,
          curve: Curves.easeOutCubic,
          builder: (context, offset, child) =>
              Transform.translate(offset: offset, child: child),
          child: child,
        ),
      );
    },
  );

  /// Subtelne wejście z boku (fade + slide right).
  static Widget fadeSlideRight({
    required Widget child,
    Duration duration = const Duration(milliseconds: 500),
  }) => Builder(
    builder: (context) {
      if (_animationsDisabled(context)) return child;
      return AnimatedOpacity(
        opacity: 1,
        duration: duration,
        child: TweenAnimationBuilder<Offset>(
          tween: Tween<Offset>(begin: const Offset(-0.1, 0), end: Offset.zero),
          duration: duration,
          curve: Curves.easeOutCubic,
          builder: (context, offset, child) =>
              Transform.translate(offset: offset, child: child),
          child: child,
        ),
      );
    },
  );

  /// Puls delikatny (np. dla przycisków).
  static Widget gentlePulse({
    required Widget child,
    double scale = 1.04,
    Duration duration = const Duration(milliseconds: 1200),
  }) => Builder(
    builder: (context) {
      if (_animationsDisabled(context)) return child;
      return TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 1.0, end: scale),
        duration: duration,
        curve: Curves.easeInOut,
        builder: (context, value, child) =>
            Transform.scale(scale: value, child: child),
        child: child,
      );
    },
  );
}
