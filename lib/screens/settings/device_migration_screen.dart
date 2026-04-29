import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/services/vault_path_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';
import 'package:calculator_vault/services/atomic_file.dart';

enum MigrationMode { usb, wifi }

class DeviceMigrationScreen extends StatefulWidget {
  final MigrationMode mode;
  const DeviceMigrationScreen({super.key, required this.mode});

  @override
  State<DeviceMigrationScreen> createState() => _DeviceMigrationScreenState();
}

class _DeviceMigrationScreenState extends State<DeviceMigrationScreen> {
  bool _isWorking = false;

  String _title(AppLocalizations l) =>
      widget.mode == MigrationMode.wifi
          ? l.deviceMigrationWifi
          : l.deviceMigration;

  String _description(AppLocalizations l) =>
      widget.mode == MigrationMode.wifi
          ? l.migrationDescWifi
          : l.migrationDescUsb;

  Future<void> _exportAsOldDevice() async {
    setState(() => _isWorking = true);

    try {
      final vaultDir = await VaultPathService.getVaultDir();
      final vaultDbPath = '${vaultDir.path}/vault_db.json';
      final settingsPath = '${vaultDir.path}/settings.json';

      String vaultData = '{}';
      String settingsData = '{}';

      final vaultFile = File(vaultDbPath);
      if (await vaultFile.exists()) {
        vaultData = await vaultFile.readAsString();
      }
      final settingsFile = File(settingsPath);
      if (await settingsFile.exists()) {
        settingsData = await settingsFile.readAsString();
      }

      // Create migration package
      final migration = {
        'type': 'vault_migration',
        'version': 2,
        'exportedAt': DateTime.now().toIso8601String(),
        'method': widget.mode == MigrationMode.wifi ? 'wifi' : 'usb',
        'vault': jsonDecode(vaultData),
        'settings': jsonDecode(settingsData),
      };

      // Save migration file
      final appDir = await getApplicationDocumentsDirectory();
      final migrationDir = Directory('${appDir.path}/PrivacySafe/Migration');
      if (!await migrationDir.exists()) {
        await migrationDir.create(recursive: true);
      }
      final migrationPath = '${migrationDir.path}/vault_migration.json';
      final migrationJson =
          const JsonEncoder.withIndent('  ').convert(migration);
      await File(migrationPath).writeAsString(migrationJson);

      if (!mounted) return;
      setState(() => _isWorking = false);

      // Share the file
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(migrationPath)],
          text: 'Calculator Vault Migration File',
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isWorking = false);
      final l = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.exportFailed('$e')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _importAsNewDevice() async {
    setState(() => _isWorking = true);

    try {
      final appDir = await getApplicationDocumentsDirectory();
      final migrationPath =
          '${appDir.path}/PrivacySafe/Migration/vault_migration.json';
      final migrationFile = File(migrationPath);

      if (!await migrationFile.exists()) {
        if (!mounted) return;
        setState(() => _isWorking = false);

        final l = AppLocalizations.of(context);
        final method = widget.mode == MigrationMode.wifi
            ? l.wifiSharing
            : l.usbBluetoothEmail;
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppTheme.surfaceContainerHigh,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: Text(l.importInstructions,
                style: AppTheme.appFont(
                    color: AppTheme.onSurface, fontWeight: FontWeight.w600)),
            content: Text(
              l.noMigrationFileInstructions(method),
              style: AppTheme.appFont(
                color: AppTheme.onSurfaceVariant,
                fontSize: 13,
                height: 1.6,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l.ok,
                    style: AppTheme.appFont(color: AppTheme.primary)),
              ),
            ],
          ),
        );
        return;
      }

      final migrationJson = await migrationFile.readAsString();
      final migration = jsonDecode(migrationJson) as Map<String, dynamic>;

      if (migration['type'] != 'vault_migration') {
        throw Exception('Invalid migration file');
      }

      // Restore vault data
      final vaultDir = await VaultPathService.getVaultDir();
      if (migration.containsKey('vault')) {
        final vaultDbPath = '${vaultDir.path}/vault_db.json';
        final vaultJson =
            const JsonEncoder.withIndent('  ').convert(migration['vault']);
        await AtomicFile.writeString(vaultDbPath, vaultJson);
      }

      // Restore settings
      if (migration.containsKey('settings')) {
        final settingsPath = '${vaultDir.path}/settings.json';
        final settingsJson =
            const JsonEncoder.withIndent('  ').convert(migration['settings']);
        await AtomicFile.writeString(settingsPath, settingsJson);
      }

      if (!mounted) return;
      setState(() => _isWorking = false);

      final l = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.migrationImported),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isWorking = false);
      final l = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.importFailed('$e')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        backgroundColor: AppTheme.surface,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _title(l),
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          children: [
            const Spacer(flex: 2),

            // Phone icons
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildPhoneIcon(),
                const SizedBox(width: 16),
                Icon(
                  widget.mode == MigrationMode.wifi
                      ? Icons.wifi
                      : Icons.fast_forward,
                  color: AppTheme.onSurfaceVariant.withAlpha(120),
                  size: 36,
                ),
                const SizedBox(width: 16),
                _buildPhoneIcon(),
              ],
            ),
            const SizedBox(height: 32),

            Text(
              _description(l),
              style: AppTheme.appFont(
                color: AppTheme.onSurfaceVariant,
                fontSize: 14,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),

            // I AM OLD DEVICE
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _isWorking ? null : _exportAsOldDevice,
                icon: const Icon(Icons.upload, size: 20),
                label: Text(l.iAmOldDevice,
                    style: AppTheme.appFont(
                        fontSize: 15, fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppTheme.primary.withAlpha(100),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // I AM NEW DEVICE
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _isWorking ? null : _importAsNewDevice,
                icon: const Icon(Icons.download, size: 20),
                label: Text(l.iAmNewDevice,
                    style: AppTheme.appFont(
                        fontSize: 15, fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppTheme.primary.withAlpha(100),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),

            if (_isWorking)
              Padding(
                padding: EdgeInsets.only(top: 24),
                child: CircularProgressIndicator(color: AppTheme.primary),
              ),

            const Spacer(flex: 3),
          ],
        ),
      ),
    );
  }

  Widget _buildPhoneIcon() {
    return Container(
      width: 80,
      height: 120,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: AppTheme.onSurfaceVariant.withAlpha(120), width: 2),
      ),
      child: Column(
        children: [
          const SizedBox(height: 6),
          Container(
            width: 24,
            height: 3,
            decoration: BoxDecoration(
              color: AppTheme.onSurfaceVariant.withAlpha(80),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const Spacer(),
          Container(
            width: 60,
            height: 72,
            color: AppTheme.surfaceContainerHighest.withAlpha(60),
          ),
          const Spacer(),
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                  color: AppTheme.onSurfaceVariant.withAlpha(80), width: 1.5),
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}
