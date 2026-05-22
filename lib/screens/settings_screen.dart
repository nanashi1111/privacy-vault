import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_ads_kit/google_ads_kit.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/main.dart' show localeNotifier, resolveLocale;
import 'package:calculator_vault/services/analytics_service.dart';
import 'package:calculator_vault/services/settings_service.dart';
import 'package:calculator_vault/services/file_service.dart';
import 'package:calculator_vault/services/vault_path_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';
import 'package:calculator_vault/screens/settings/advanced_settings_screen.dart';
import 'package:calculator_vault/screens/settings/general_settings_screen.dart';
import 'package:calculator_vault/screens/settings/private_camera_screen.dart';
import 'package:calculator_vault/screens/settings/safe_settings_screen.dart';
import 'package:calculator_vault/screens/settings/disguise_icon_screen.dart';
import 'package:calculator_vault/screens/settings/retrieve_files_screen.dart';
import 'package:calculator_vault/screens/settings/backup_screen.dart';
import 'package:calculator_vault/screens/settings/device_migration_screen.dart';
import 'package:calculator_vault/screens/settings/settings_widgets.dart';
import 'package:calculator_vault/services/temp_file_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {

  String _cacheSize = '...';
  final NativeAdController _nativeAdController = NativeAdController(templateType: TemplateType.small);

  @override
  void initState() {
    super.initState();
    AnalyticsService.instance.logScreenView('settings');
    _nativeAdController.load();
    _computeCacheSize();
  }

  @override
  void dispose() {
    _nativeAdController.dispose();
    super.dispose();
  }

  Future<void> _computeCacheSize() async {
    try {
      final tempDir = await getTemporaryDirectory();
      int totalBytes = 0;
      if (await tempDir.exists()) {
        await for (final entity in tempDir.list(recursive: true)) {
          if (entity is File) {
            totalBytes += await entity.length();
          }
        }
      }
      if (!mounted) return;
      setState(() {
        if (totalBytes < 1024) {
          _cacheSize = '$totalBytes B';
        } else if (totalBytes < 1024 * 1024) {
          _cacheSize = '${(totalBytes / 1024).toStringAsFixed(1)} KB';
        } else {
          _cacheSize = '${(totalBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
        }
      });
    } catch (_) {
      if (mounted) setState(() => _cacheSize = '0 B');
    }
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => screen))
        .then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          l.settings,
          style: TextStyle(
            color: AppTheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section 1: Core Settings
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Column(
                children: [
                  _SettingsTile(
                    iconBgColor: Colors.grey.withAlpha(50),
                    iconColor: Colors.grey,
                    icon: Icons.settings,
                    label: l.general,
                    onTap: () =>
                        _push(context, const GeneralSettingsScreen()),
                  ),
                  const SizedBox(height: 6),
                  _SettingsTile(
                    iconBgColor: AppTheme.primary.withAlpha(50),
                    iconColor: AppTheme.primary,
                    icon: Icons.shield,
                    label: l.safe,
                    onTap: () =>
                        _push(context, const SafeSettingsScreen()),
                  ),
                  const SizedBox(height: 6),
                  _SettingsTile(
                    iconBgColor: colorScheme.tertiaryContainer.withAlpha(50),
                    iconColor: AppTheme.tertiary,
                    icon: Icons.apps,
                    label: l.disguiseIcon,
                    onTap: () =>
                        _push(context, const DisguiseIconScreen()),
                  ),
                  const SizedBox(height: 6),
                  _SettingsTile(
                    iconBgColor: colorScheme.outlineVariant.withAlpha(50),
                    iconColor: colorScheme.onSurface,
                    icon: Icons.photo_camera,
                    label: l.privateCamera,
                    onTap: () =>
                        _push(context, const PrivateCameraScreen()),
                  ),
                  const SizedBox(height: 6),
                  _SettingsTile(
                    iconBgColor: colorScheme.secondaryContainer.withAlpha(50),
                    iconColor: AppTheme.secondary,
                    icon: Icons.admin_panel_settings,
                    label: l.advanced,
                    onTap: () =>
                        _push(context, const AdvancedSettingsScreen()),
                  ),
                ],
              ),
            ),

            // Thick dark divider
            Container(height: 12, color: AppTheme.surfaceContainerLowest),

            // Section 2: Tools
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  _SettingsTile(
                    iconBgColor: AppTheme.primary.withAlpha(50),
                    iconColor: AppTheme.primary,
                    icon: Icons.restore,
                    label: l.retrieveLostFiles,
                    onTap: () =>
                        _push(context, const RetrieveFilesScreen()),
                  ),
                  const SizedBox(height: 6),
                  _SettingsTile(
                    iconBgColor: AppTheme.secondary.withAlpha(50),
                    iconColor: AppTheme.secondary,
                    icon: Icons.history,
                    label: l.restoreOldVersionData,
                    onTap: () => _restoreOldVersionData(),
                  ),
                  const SizedBox(height: 6),
                  _SettingsTile(
                    iconBgColor: AppTheme.primary.withAlpha(50),
                    iconColor: AppTheme.primary,
                    icon: Icons.cloud_upload,
                    label: l.backUp,
                    onTap: () =>
                        _push(context, const BackupScreen()),
                  ),
                  const SizedBox(height: 6),
                  _SettingsTile(
                    iconBgColor: colorScheme.tertiaryContainer.withAlpha(50),
                    iconColor: AppTheme.tertiary,
                    icon: Icons.smartphone,
                    label: l.deviceMigration,
                    onTap: () => _push(
                        context, const DeviceMigrationScreen(mode: MigrationMode.usb)),
                  ),
                  const SizedBox(height: 6),
                  _SettingsTile(
                    iconBgColor: colorScheme.tertiaryContainer.withAlpha(50),
                    iconColor: AppTheme.tertiary,
                    icon: Icons.wifi,
                    label: l.deviceMigrationWifi,
                    onTap: () => _push(
                        context, const DeviceMigrationScreen(mode: MigrationMode.wifi)),
                  ),
                  const SizedBox(height: 6),
                  _SettingsTile(
                    iconBgColor: Colors.grey.withAlpha(50),
                    iconColor: Colors.grey,
                    icon: Icons.language,
                    label: l.changeLanguage,
                    trailingText: SettingsService.getString('language'),
                    trailingTextColor: colorScheme.onSurface.withAlpha(128),
                    onTap: () => _showLanguageDialog(context),
                  ),
                  const SizedBox(height: 6),
                  _SettingsTile(
                    iconBgColor: colorScheme.tertiaryContainer.withAlpha(50),
                    iconColor: AppTheme.tertiary,
                    icon: Icons.share,
                    label: l.share,
                    onTap: () => _shareApp(),
                  ),
                  const SizedBox(height: 6),
                  _SettingsTile(
                    iconBgColor: colorScheme.error.withAlpha(50),
                    iconColor: colorScheme.error,
                    icon: Icons.cleaning_services,
                    label: l.clearCache,
                    trailingText: _cacheSize,
                    trailingTextColor: colorScheme.error,
                    onTap: () => _clearCache(),
                  ),
                  const SizedBox(height: 6),
                  _SettingsTile(
                    iconBgColor: colorScheme.primaryContainer.withAlpha(50),
                    iconColor: AppTheme.primary,
                    icon: Icons.memory,
                    label: l.clearMemory,
                    onTap: () => _clearMemory(),
                  ),
                ],
              ),
            ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
          NativeAdWidget(
            controller: _nativeAdController,
            collapsible: false,
          ),
        ],
      ),
    );
  }

  // ── Language dialog ──────────────────────────────────────────────────

  void _showLanguageDialog(BuildContext context) async {
    final languages = [
      'Auto',
      '简体中文',
      '繁體中文',
      'English',
      'Tiếng Việt',
      '日本語',
      'Español',
      'العربية',
      'Русский',
      'Português',
      'Français',
      '한국어',
      'Deutsch',
      'Italiano',
      'ภาษาไทย',
      'हिन्दी',
    ];
    final current = SettingsService.getString('language');
    final loc = AppLocalizations.of(context);
    final result = await showRadioDialog<String>(
      context: context,
      title: loc.changeLanguage,
      items: languages.map((lang) => RadioItem(value: lang, label: lang)).toList(),
      current: current,
    );
    if (result != null) {
      await SettingsService.set('language', result);
      localeNotifier.value = resolveLocale();
      AppTheme.setLocale(localeNotifier.value?.languageCode ?? 'en');
      if (mounted) setState(() {});
    }
  }

  // ── Share app ───────────────────────────────────────────────────────

  Future<void> _shareApp() async {
    await SharePlus.instance.share(
      ShareParams(
        text: 'Check out CalcSafe - Hide your private files securely!\n'
            'Download: https://play.google.com/store/apps/details?id=com.bebu.calculator_vault',
      ),
    );
  }

  // ── Clear cache ─────────────────────────────────────────────────────

  Future<void> _clearCache() async {
    final l = AppLocalizations.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          l.clearCache,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          l.cacheClearMsg(_cacheSize),
          style: AppTheme.appFont(
            color: AppTheme.onSurfaceVariant,
            fontSize: 13,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.cancel,
                style: AppTheme.appFont(color: AppTheme.onSurfaceVariant)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.clear,
                style: AppTheme.appFont(color: AppTheme.error)),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        await for (final entity in tempDir.list()) {
          try {
            if (entity is File) {
              await entity.delete();
            } else if (entity is Directory) {
              await entity.delete(recursive: true);
            }
          } catch (_) {}
        }
      }
    } catch (_) {}

    if (!mounted) return;
    await _computeCacheSize();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l.cacheCleared),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ── Clear memory ────────────────────────────────────────────────────

  Future<void> _clearMemory() async {
    final l = AppLocalizations.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          l.clearMemory,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          l.clearMemoryDesc,
          style: AppTheme.appFont(
            color: AppTheme.onSurfaceVariant,
            fontSize: 13,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.cancel,
                style: AppTheme.appFont(color: AppTheme.onSurfaceVariant)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.clear,
                style: AppTheme.appFont(color: AppTheme.error)),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      final vaultDir = await VaultPathService.getVaultDir();
      final tempVaultDir = Directory('${vaultDir.path}/temp');
      if (await tempVaultDir.exists()) {
        await tempVaultDir.delete(recursive: true);
      }
      await TempFileService.purgeAll();
      // Also clear image cache
      imageCache.clear();
      imageCache.clearLiveImages();
    } catch (_) {}

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l.memoryCleared),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ── Restore old version data ────────────────────────────────────────

  Future<void> _restoreOldVersionData() async {
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppTheme.primary),
            const SizedBox(height: 20),
            Text(
              AppLocalizations.of(context).scanningOldVersion,
              style: AppTheme.appFont(
                color: AppTheme.onSurface,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );

    // Scan for old vault data directories
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;
    Navigator.of(context).pop(); // close progress dialog

    int foundFiles = 0;
    try {
      final vaultDir = await VaultPathService.getVaultDir();
      if (await vaultDir.exists()) {
        await for (final entity in vaultDir.list(recursive: true)) {
          if (entity is File && entity.path.endsWith('.enc')) {
            foundFiles++;
          }
        }
      }
    } catch (_) {}

    if (!mounted) return;

    final totalVaultFiles = FileService.getTotalCount();
    final orphanedFiles = foundFiles - totalVaultFiles;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          AppLocalizations.of(context).scanComplete,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          orphanedFiles > 0
              ? AppLocalizations.of(context).orphanedFilesFound(orphanedFiles)
              : AppLocalizations.of(context).noOldVersionData,
          style: AppTheme.appFont(
            color: AppTheme.onSurfaceVariant,
            fontSize: 13,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppLocalizations.of(context).ok,
                style: AppTheme.appFont(color: AppTheme.primary)),
          ),
        ],
      ),
    );
  }
}

// ── Settings tile (card style for main screen) ────────────────────────────

class _SettingsTile extends StatelessWidget {
  final Color iconBgColor;
  final Color iconColor;
  final IconData icon;
  final String label;
  final String? trailingText;
  final Color? trailingTextColor;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.iconBgColor,
    required this.iconColor,
    required this.icon,
    required this.label,
    this.trailingText,
    this.trailingTextColor,
    required this.onTap,
  });

  static Color get _cardBg => AppTheme.surfaceContainer;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: iconBgColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 18, color: iconColor),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (trailingText != null) ...[
                  Text(
                    trailingText!,
                    style: TextStyle(
                      color: trailingTextColor ??
                          Theme.of(context).colorScheme.onSurface.withAlpha(128),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
                Icon(
                  Icons.chevron_right,
                  color: Theme.of(context).colorScheme.onSurface.withAlpha(64),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
