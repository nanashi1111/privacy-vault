import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Reusable AppBar that supports:
/// - [title]: displayed centered
/// - [showMenuIcon]: shows hamburger icon that opens the scaffold drawer
/// - [showBackArrow]: shows back arrow that pops the current route
/// - [actions]: optional trailing action widgets
///
/// Applies a frosted-glass effect over the dark surface.
class CommonAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CommonAppBar({
    super.key,
    required this.title,
    this.showMenuIcon = false,
    this.showBackArrow = false,
    this.actions,
  });

  final String title;
  final bool showMenuIcon;
  final bool showBackArrow;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    Widget? leading;

    if (showBackArrow) {
      leading = IconButton(
        icon: const Icon(Icons.arrow_back_rounded),
        tooltip: 'Back',
        onPressed: () {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        },
      );
    } else if (showMenuIcon) {
      leading = IconButton(
        icon: const Icon(Icons.menu_rounded),
        tooltip: 'Menu',
        onPressed: () => Scaffold.of(context).openDrawer(),
      );
    }

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: AppBar(
          backgroundColor: AppTheme.surface.withAlpha(220),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          leading: leading,
          title: Text(
            title,
            style: AppTheme.appFont(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppTheme.onSurface,
            ),
          ),
          actions: actions,
          iconTheme: IconThemeData(color: AppTheme.onSurface),
        ),
      ),
    );
  }
}
