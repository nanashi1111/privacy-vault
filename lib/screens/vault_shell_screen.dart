import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../widgets/navigation_shell_provider.dart';

/// Shell screen that wraps all vault-section screens.
///
/// It no longer owns a [Scaffold] or [Drawer]. Instead it provides the
/// [StatefulNavigationShell] via [NavigationShellProvider] so that each
/// child screen's [AppScaffold] can build its own drawer.
class VaultShellScreen extends StatelessWidget {
  const VaultShellScreen({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return NavigationShellProvider(
      navigationShell: navigationShell,
      child: navigationShell,
    );
  }
}
