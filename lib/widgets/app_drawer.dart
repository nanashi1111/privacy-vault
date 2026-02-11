import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/main.dart' show isDarkModeNotifier;
import 'package:calculator_vault/services/settings_service.dart';
import '../theme/app_theme.dart';
import 'navigation_shell_provider.dart';

/// Global navigation drawer for the vault section.
/// Uses [StatefulNavigationShell.goBranch] for tab-level navigation
/// and [context.go] for pushed routes (Settings, About).
///
/// The navigation shell is obtained from [NavigationShellProvider] rather
/// than being passed as a constructor parameter.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    // Force dependency on Theme so this rebuilds when theme color/mode changes.
    Theme.of(context);
    final l = AppLocalizations.of(context);
    final navigationShell = NavigationShellProvider.of(context).navigationShell;
    final currentIndex = navigationShell.currentIndex;

    return Drawer(
      backgroundColor: AppTheme.surface,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Branding header ───────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
              child: Text(
                'CalcSafe',
                style: AppTheme.appFont(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  fontStyle: FontStyle.italic,
                  color: AppTheme.primary,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: Text(
                l.yourSecretsGuarded,
                style: AppTheme.appFont(
                  fontSize: 12,
                  color: AppTheme.onSurfaceVariant,
                ),
              ),
            ),
            Divider(color: AppTheme.outlineVariant, height: 1),

            // ── Main navigation items (branches) ────────────────────
            Expanded(
              child: ListView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                children: [
                  _DrawerItem(
                    icon: Icons.lock_outline,
                    activeIcon: Icons.lock,
                    label: l.vault,
                    isActive: currentIndex == 0,
                    onTap: () => _goToBranch(context, navigationShell, 0),
                  ),
                  _DrawerItem(
                    icon: Icons.note_alt_outlined,
                    activeIcon: Icons.note_alt,
                    label: l.notes,
                    isActive: currentIndex == 1,
                    onTap: () => _goToBranch(context, navigationShell, 1),
                  ),
                  _DrawerItem(
                    icon: Icons.delete_outline,
                    activeIcon: Icons.delete,
                    label: l.recycleBin,
                    isActive: currentIndex == 2,
                    onTap: () => _goToBranch(context, navigationShell, 2),
                  ),

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Divider(color: Color(0xFF2A2A2A), height: 1),
                  ),

                  // ── Settings & About (pushed routes) ────────────────
                  _DrawerItem(
                    icon: Icons.settings_outlined,
                    activeIcon: Icons.settings,
                    label: l.settings,
                    isActive: false,
                    onTap: () => _goToRoute(context, '/settings'),
                  ),
                  _DrawerItem(
                    icon: Icons.info_outline,
                    activeIcon: Icons.info,
                    label: l.about,
                    isActive: false,
                    onTap: () => _goToRoute(context, '/about'),
                  ),
                ],
              ),
            ),

            // ── Dark / Light mode toggle ─────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Divider(color: AppTheme.outlineVariant, height: 1),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    AppTheme.isDarkMode
                        ? Icons.dark_mode
                        : Icons.light_mode,
                    size: 22,
                    color: AppTheme.primary,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      AppTheme.isDarkMode ? l.darkMode : l.lightMode,
                      style: AppTheme.appFont(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: AppTheme.onSurface,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 28,
                    child: Switch(
                      value: AppTheme.isDarkMode,
                      activeThumbColor: AppTheme.primary,
                      activeTrackColor: AppTheme.primary.withAlpha(80),
                      inactiveThumbColor: AppTheme.onSurfaceVariant,
                      inactiveTrackColor: AppTheme.outlineVariant,
                      onChanged: (bool isDark) async {
                        await SettingsService.set('isDarkMode', isDark);
                        isDarkModeNotifier.value = isDark;
                      },
                    ),
                  ),
                ],
              ),
            ),

            // ── Footer ───────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Text(
                'v1.0.0',
                style: AppTheme.appFont(
                  fontSize: 11,
                  color: AppTheme.onSurfaceVariant.withAlpha(120),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Switch to a shell branch (tab) via the navigation shell.
  void _goToBranch(
      BuildContext context, StatefulNavigationShell shell, int index) {
    Navigator.of(context).pop(); // close drawer
    shell.goBranch(index);
  }

  /// Navigate to a pushed route (Settings, About).
  void _goToRoute(BuildContext context, String route) {
    Navigator.of(context).pop(); // close drawer
    context.push(route);
  }
}

// ── Single drawer item ──────────────────────────────────────────────────
class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: isActive ? AppTheme.primary.withAlpha(26) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          splashColor: AppTheme.primary.withAlpha(30),
          highlightColor: AppTheme.primary.withAlpha(15),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(
                  isActive ? activeIcon : icon,
                  size: 22,
                  color:
                      isActive ? AppTheme.primary : AppTheme.onSurfaceVariant,
                ),
                const SizedBox(width: 16),
                Text(
                  label,
                  style: AppTheme.appFont(
                    fontSize: 14,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                    color: isActive ? AppTheme.primary : AppTheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
