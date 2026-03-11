import 'dart:ui';

import 'package:flutter/material.dart';

import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/screens/file_browser_screen.dart';
import 'package:calculator_vault/theme/app_theme.dart' show AppTheme;

/// Full-screen grid overlay shown when the user taps "+" on the vault home.
/// Matches the reference design: blurred dark background, rounded-square icon
/// buttons arranged in a centered grid, close FAB at bottom-right.
class VaultFabMenu extends StatefulWidget {
  const VaultFabMenu({super.key});

  @override
  State<VaultFabMenu> createState() => _VaultFabMenuState();
}

class _VaultFabMenuState extends State<VaultFabMenu>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;

  Color get _primaryTeal => AppTheme.primaryContainer;

  // 7 menu items matching the reference image layout
  List<_MenuItem> _items(AppLocalizations l) => [
    _MenuItem(l.pictures, Icons.photo, AppTheme.primaryContainer, 'images', 'Pictures'),
    _MenuItem(l.document, Icons.description, const Color(0xFF8B2500), null, 'Files'),
    _MenuItem(l.captureVideo, Icons.videocam, const Color(0xFF5C3DAA), 'videos', 'Videos'),
    _MenuItem(l.allFiles, Icons.folder, const Color(0xFF2E6DB4), null, null),
    _MenuItem(l.takePhoto, Icons.camera, const Color(0xFFC62828), 'images', 'Pictures'),
    _MenuItem(l.audios, Icons.music_note, const Color(0xFFE65100), 'audio', 'Files'),
    _MenuItem(l.videos, Icons.movie, const Color(0xFF8B2500), 'videos', 'Videos'),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _close() async {
    await _controller.reverse();
    if (mounted) Navigator.of(context).pop();
  }

  void _onItemTap(_MenuItem item) async {
    // Close overlay first
    await _controller.reverse();
    if (!mounted) return;
    Navigator.of(context).pop();

    // Navigate to file browser with the right filter
    if (!mounted) return;
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => FileBrowserScreen(
          filterType: item.filterType,
          preSelectedFolder: item.preSelectedFolder,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Stack(
          children: [
            // Blurred dark backdrop
            Positioned.fill(
              child: GestureDetector(
                onTap: _close,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: Container(color: Colors.black.withAlpha(179)),
                ),
              ),
            ),

            // Grid of menu items — centered
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 20,
                  runSpacing: 20,
                  children: _items(AppLocalizations.of(context)).asMap().entries.map((entry) {
                    final index = entry.key;
                    final item = entry.value;
                    return ScaleTransition(
                      scale: CurvedAnimation(
                        parent: _controller,
                        curve: Interval(
                          (0.06 * index).clamp(0.0, 0.5),
                          ((0.06 * index) + 0.5).clamp(0.5, 1.0),
                          curve: Curves.easeOutBack,
                        ),
                      ),
                      child: _MenuButton(
                        item: item,
                        onTap: () => _onItemTap(item),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

            // Close FAB at bottom-right
            Positioned(
              right: 24,
              bottom: 80,
              child: ScaleTransition(
                scale: _fadeAnimation,
                child: FloatingActionButton(
                  backgroundColor: _primaryTeal,
                  onPressed: _close,
                  child: const Icon(Icons.close, color: Colors.white),
                ),
              ),
            ),

          ],
        ),
      ),
    );
  }
}

// ── Data model ───────────────────────────────────────────────────────────

class _MenuItem {
  final String label;
  final IconData icon;
  final Color color;
  final String? filterType;       // for FileBrowserScreen
  final String? preSelectedFolder; // for FileBrowserScreen

  const _MenuItem(
      this.label, this.icon, this.color, this.filterType, this.preSelectedFolder);
}

// ── Rounded-square button (matches reference app icon style) ─────────────

class _MenuButton extends StatelessWidget {
  final _MenuItem item;
  final VoidCallback onTap;

  const _MenuButton({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 80,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: item.color,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(item.icon, color: Colors.white, size: 28),
            ),
            const SizedBox(height: 8),
            Text(
              item.label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFFE5E2E1),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
