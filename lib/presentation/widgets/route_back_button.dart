import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Returns to the previous location when possible, or to a safe tab when the
/// current route was opened directly (for example, from a deep link).
void goBackOrFallback(BuildContext context, String fallbackLocation) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(fallbackLocation);
  }
}

/// Handles Android/system back for full-screen routes outside the tab shell.
///
/// A pushed route is popped normally. A route with no prior location navigates
/// to its safe tab instead of leaving the user stranded on a deep link.
class RouteBackScope extends StatelessWidget {
  final String fallbackLocation;
  final Widget child;

  const RouteBackScope({
    super.key,
    required this.fallbackLocation,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: context.canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) goBackOrFallback(context, fallbackLocation);
      },
      child: child,
    );
  }
}

/// Consistent visible back affordance for full-screen routes outside the tabs.
class RouteBackButton extends StatelessWidget {
  final String fallbackLocation;

  const RouteBackButton({
    super.key,
    required this.fallbackLocation,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Wróć',
      icon: const Icon(Icons.arrow_back_rounded),
      onPressed: () => goBackOrFallback(context, fallbackLocation),
    );
  }
}
