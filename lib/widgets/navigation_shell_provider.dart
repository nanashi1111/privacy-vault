import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// InheritedWidget that provides the [StatefulNavigationShell] to descendant
/// widgets so that the drawer and other navigation-aware widgets can access
/// it without receiving it as a constructor parameter.
class NavigationShellProvider extends InheritedWidget {
  const NavigationShellProvider({
    super.key,
    required this.navigationShell,
    required super.child,
  });

  final StatefulNavigationShell navigationShell;

  /// Retrieve the nearest [NavigationShellProvider] from the widget tree.
  static NavigationShellProvider of(BuildContext context) {
    final provider =
        context.dependOnInheritedWidgetOfExactType<NavigationShellProvider>();
    assert(provider != null,
        'No NavigationShellProvider found in the widget tree.');
    return provider!;
  }

  @override
  bool updateShouldNotify(NavigationShellProvider oldWidget) =>
      navigationShell != oldWidget.navigationShell;
}
