import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/services/file_service.dart';
import 'package:calculator_vault/services/settings_service.dart';
import 'package:calculator_vault/services/vault_path_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';
import 'settings_widgets.dart';
import 'package:calculator_vault/services/atomic_file.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _isWorking = false;
  String? _lastBackupInfo;

  @override
  void initState() {
    super.initState();
    _checkExistingBackup();
  }

  Future<String> _getBackupPath() async {
    final vaultDir = await VaultPathService.getVaultDir();
    return '${vaultDir.path}/SecondSpaceBackup.db';
  }

  Future<void> _checkExistingBackup() async {
    try {
      final backupPath = await _getBackupPath();
      final file = File(backupPath);
      if (await file.exists()) {
        final stat = await file.stat();
        final modified = stat.modified;
        final sizeKb = (stat.size / 1024).toStringAsFixed(1);
        if (mounted) {
          setState(() {
            _lastBackupInfo =
                'Last backup: ${modified.day}/${modified.month}/${modified.year} '
                '${modified.hour.toString().padLeft(2, '0')}:${modified.minute.toString().padLeft(2, '0')} '
                '(${sizeKb} KB)';
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _backupNow() async {
    setState(() => _isWorking = true);

    try {
      final backupPath = await _getBackupPath();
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

      // Create backup JSON
      final backup = {
        'version': 2,
        'createdAt': DateTime.now().toIso8601String(),
        'vault': jsonDecode(vaultData),
        'settings': jsonDecode(settingsData),
      };

      final backupJson = const JsonEncoder.withIndent('  ').convert(backup);
      await File(backupPath).writeAsString(backupJson);

      if (!mounted) return;
      await _checkExistingBackup();
      setState(() => _isWorking = false);

      final l = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.backupCompleted),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isWorking = false);
      final l = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.backupFailed('$e')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _restoreBackup() async {
    final l = AppLocalizations.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          l.restoreBackup,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          l.restoreWarning,
          style: AppTheme.appFont(
            color: AppTheme.onSurfaceVariant,
            fontSize: 13,
            height: 1.5,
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
            child: Text(l.restore,
                style: AppTheme.appFont(
                    color: const Color(0xFFFFB4AB),
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() => _isWorking = true);

    try {
      final backupPath = await _getBackupPath();
      final backupFile = File(backupPath);

      if (!await backupFile.exists()) {
        if (!mounted) return;
        setState(() => _isWorking = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l.noBackupFound),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      final backupJson = await backupFile.readAsString();
      final backup = jsonDecode(backupJson) as Map<String, dynamic>;

      final vaultDir = await VaultPathService.getVaultDir();

      // Restore vault data
      if (backup.containsKey('vault')) {
        final vaultDbPath = '${vaultDir.path}/vault_db.json';
        final vaultJson =
            const JsonEncoder.withIndent('  ').convert(backup['vault']);
        await AtomicFile.writeString(vaultDbPath, vaultJson);
      }

      // Restore settings
      if (backup.containsKey('settings')) {
        final settingsPath = '${vaultDir.path}/settings.json';
        final settingsJson =
            const JsonEncoder.withIndent('  ').convert(backup['settings']);
        await AtomicFile.writeString(settingsPath, settingsJson);
      }

      // Reinitialize services with force reload
      await FileService.init(force: true);
      await SettingsService.init(force: true);

      if (!mounted) return;
      setState(() => _isWorking = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.backupRestoredRestart),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isWorking = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.restoreFailed('$e')),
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
          l.backUp,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: ListView(
        children: [
          if (_lastBackupInfo != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(12),
                  border: Border(
                    left: BorderSide(color: AppTheme.primary, width: 3),
                  ),
                ),
                child: Text(
                  _lastBackupInfo!,
                  style: AppTheme.appFont(
                    color: AppTheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          SettingsTileNav(
            label: l.backUpNow,
            subtitle: l.backupPathDesc,
            onTap: _isWorking ? () {} : _backupNow,
          ),
          const SettingsDivider(),
          SettingsTileNav(
            label: l.restoreTheBackup,
            subtitle: l.restorePathDesc,
            onTap: _isWorking ? () {} : _restoreBackup,
          ),
          if (_isWorking)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: CircularProgressIndicator(color: AppTheme.primary),
              ),
            ),
        ],
      ),
    );
  }
}
