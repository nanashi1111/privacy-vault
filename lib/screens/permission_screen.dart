import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/services/file_service.dart';
import 'package:calculator_vault/services/settings_service.dart';
import 'package:calculator_vault/services/vault_path_service.dart';
import '../theme/app_theme.dart';

/// Full-screen permission request gate. Shown after the calculator PIN unlock
/// only if storage/media permissions have not yet been granted.
class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  /// Check if all required permissions are already granted.
  /// Public so the app-level lock/unlock logic can call it without showing
  /// the permission screen.
  static Future<bool> hasAllPermissions() async {
    // On iOS the app uses sandboxed storage and permissions are requested
    // on-demand when the user accesses camera or photo library, so the
    // permission gate is not needed.
    if (Platform.isIOS) return true;

    final storage = await Permission.storage.status;
    final camera = await Permission.camera.status;
    final manageStorage = await Permission.manageExternalStorage.status;
    // On Android 11+ MANAGE_EXTERNAL_STORAGE is the only permission that lets
    // us write to /storage/emulated/0/<custom-folder>/. On API <30 the
    // permission doesn't exist and reports as restricted; legacy storage is
    // sufficient there.
    final hasFileAccess = manageStorage.isRestricted
        ? storage.isGranted
        : manageStorage.isGranted;
    return hasFileAccess && camera.isGranted;
  }

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen>
    with WidgetsBindingObserver {
  bool _requesting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkAndSkip();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkAndSkip();
    }
  }

  Future<void> _checkAndSkip() async {
    if (await PermissionScreen.hasAllPermissions()) {
      await _reloadServices();
      if (mounted) context.go('/vault');
    }
  }

  /// Re-initialize services after storage permission is granted so they
  /// can read the vault data from external storage.
  Future<void> _reloadServices() async {
    await VaultPathService.migrateIfNeeded();
    await FileService.init(force: true);
    await SettingsService.init(force: true);
  }

  Future<void> _requestPermissions() async {
    setState(() => _requesting = true);

    if (Platform.isIOS) {
      final statuses = await [
        Permission.camera,
        Permission.photos,
      ].request();

      final cameraGranted = statuses[Permission.camera]!.isGranted;
      final photosGranted = statuses[Permission.photos]!.isGranted;

      if (mounted) {
        setState(() => _requesting = false);

        if (cameraGranted && photosGranted) {
          context.go('/vault');
        } else if (statuses.values.any((s) => s.isPermanentlyDenied)) {
          _showSettingsDialog();
        } else {
          _showDeniedSnackbar();
        }
      }
      return;
    }

    Map<Permission, PermissionStatus> statuses = await [
      Permission.storage,
      Permission.camera,
      Permission.manageExternalStorage,
    ].request();

    final manageStatus = statuses[Permission.manageExternalStorage]!;
    final storageGranted = manageStatus.isRestricted
        ? statuses[Permission.storage]!.isGranted
        : manageStatus.isGranted;
    final cameraGranted = statuses[Permission.camera]!.isGranted;

    if (mounted) {
      setState(() => _requesting = false);

      if (storageGranted && cameraGranted) {
        await _reloadServices();
        context.go('/vault');
      } else if (statuses.values.any((s) => s.isPermanentlyDenied)) {
        _showSettingsDialog();
      } else {
        _showDeniedSnackbar();
      }
    }
  }

  void _showDeniedSnackbar() {
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l.allPermissionsRequired, style: AppTheme.appFont()),
        backgroundColor: AppTheme.surfaceContainerHigh,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _showSettingsDialog() {
    final l = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        title: Text(
          l.permissionRequired,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          l.enableInDeviceSettings,
          style: AppTheme.appFont(
            color: AppTheme.onSurfaceVariant,
            fontSize: 14,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              l.cancel,
              style: AppTheme.appFont(color: AppTheme.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              openAppSettings();
            },
            child: Text(
              l.openSettings,
              style: AppTheme.appFont(
                color: AppTheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            children: [
              const Spacer(flex: 2),

              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.primary.withAlpha(20),
                ),
                child: Icon(
                  Icons.security,
                  size: 56,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(height: 32),

              Text(
                l.secureAccessRequired,
                style: AppTheme.appFont(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),

              Text(
                l.permissionDesc,
                style: AppTheme.appFont(
                  fontSize: 14,
                  color: AppTheme.onSurfaceVariant,
                  height: 1.6,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),

              _PermissionItem(
                icon: Icons.folder_outlined,
                label: l.storageAccess,
                description: l.storageAccessDesc,
              ),
              const SizedBox(height: 12),
              _PermissionItem(
                icon: Icons.camera_alt_outlined,
                label: l.cameraAccess,
                description: l.cameraAccessDesc,
              ),
              const SizedBox(height: 12),
              _PermissionItem(
                icon: Icons.photo_library_outlined,
                label: l.mediaAccess,
                description: l.mediaAccessDesc,
              ),

              const Spacer(flex: 2),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _requesting ? null : _requestPermissions,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: AppTheme.surface,
                    disabledBackgroundColor: AppTheme.primary.withAlpha(100),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: _requesting
                      ? SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppTheme.surface,
                          ),
                        )
                      : Text(
                          l.grantPermissions,
                          style: AppTheme.appFont(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),

              Text(
                l.permissionsRequired,
                style: AppTheme.appFont(
                  fontSize: 12,
                  color: AppTheme.onSurfaceVariant.withAlpha(120),
                ),
                textAlign: TextAlign.center,
              ),

              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

class _PermissionItem extends StatelessWidget {
  const _PermissionItem({
    required this.icon,
    required this.label,
    required this.description,
  });

  final IconData icon;
  final String label;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.primary.withAlpha(20),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppTheme.primary, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTheme.appFont(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: AppTheme.appFont(
                    fontSize: 12,
                    color: AppTheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.check_circle_outline,
            color: AppTheme.onSurfaceVariant,
            size: 20,
          ),
        ],
      ),
    );
  }
}
