import 'dart:io';

import 'package:flutter/material.dart';
import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/services/file_service.dart';
import 'package:calculator_vault/services/vault_path_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';
import 'settings_widgets.dart';

class RetrieveFilesScreen extends StatefulWidget {
  const RetrieveFilesScreen({super.key});

  @override
  State<RetrieveFilesScreen> createState() => _RetrieveFilesScreenState();
}

class _RetrieveFilesScreenState extends State<RetrieveFilesScreen> {
  bool _isScanning = false;

  Future<void> _automaticRetrieval() async {
    setState(() => _isScanning = true);

    try {
      final vaultDir = await VaultPathService.getVaultDir();

      if (!await vaultDir.exists()) {
        if (!mounted) return;
        setState(() => _isScanning = false);
        final l = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l.noVaultDataFound),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      // Scan for .enc files that are not tracked in the vault database
      final trackedPaths = <String>{};
      final allFiles = FileService.getFilesInFolder('Pictures') +
          FileService.getFilesInFolder('Videos') +
          FileService.getFilesInFolder('Files');
      // Also check custom folders
      for (final folder in FileService.getCustomFolders()) {
        allFiles.addAll(FileService.getFilesInFolder(folder));
      }
      // Also include deleted files in tracking
      for (final f in FileService.getRecycleBinFiles()) {
        trackedPaths.add(f.vaultPath);
      }
      for (final f in allFiles) {
        trackedPaths.add(f.vaultPath);
      }

      final orphanedFiles = <File>[];
      await for (final entity in vaultDir.list(recursive: true)) {
        if (entity is File && entity.path.endsWith('.enc')) {
          if (!trackedPaths.contains(entity.path)) {
            orphanedFiles.add(entity);
          }
        }
      }

      if (!mounted) return;
      setState(() => _isScanning = false);

      final l = AppLocalizations.of(context);

      if (orphanedFiles.isEmpty) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppTheme.surfaceContainerHigh,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(l.scanComplete,
                style: AppTheme.appFont(
                    color: AppTheme.onSurface, fontWeight: FontWeight.w600)),
            content: Text(
              l.noLostFilesFoundDesc,
              style: AppTheme.appFont(
                color: AppTheme.onSurfaceVariant,
                fontSize: 13,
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

      // Found orphaned files — offer to recover
      final recover = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppTheme.surfaceContainerHigh,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(l.foundLostFiles(orphanedFiles.length),
              style: AppTheme.appFont(
                  color: AppTheme.onSurface, fontWeight: FontWeight.w600)),
          content: Text(
            l.foundLostFilesDesc(orphanedFiles.length),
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
              child: Text(l.recover,
                  style: AppTheme.appFont(
                      color: AppTheme.primary, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );

      if (recover != true || !mounted) return;

      // Recover files by adding them to the vault database
      int recovered = 0;
      for (final file in orphanedFiles) {
        try {
          final stat = await file.stat();
          final name = file.path.split('/').last.split('\\').last;
          FileService.recoverOrphanedFile(
            vaultPath: file.path,
            originalName: 'recovered_$name',
            folder: 'Files',
            sizeBytes: stat.size,
          );
          recovered++;
        } catch (_) {}
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.filesRecoveredToFolder(recovered)),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isScanning = false);
      final l = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.scanError('$e')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _manualRetrieval() {
    final l = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(l.manualRetrieval,
            style: AppTheme.appFont(
                color: AppTheme.onSurface, fontWeight: FontWeight.w600)),
        content: Text(
          l.manualRetrievalInstructions,
          style: AppTheme.appFont(
            color: AppTheme.onSurfaceVariant,
            fontSize: 13,
            height: 1.6,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child:
                Text(l.ok, style: AppTheme.appFont(color: AppTheme.primary)),
          ),
        ],
      ),
    );
  }

  void _showPreventionHelp() {
    final l = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(l.preventingLostFilesTitle,
            style: AppTheme.appFont(
                color: AppTheme.onSurface, fontWeight: FontWeight.w600)),
        content: Text(
          l.preventingLostFilesInstructions,
          style: AppTheme.appFont(
            color: AppTheme.onSurfaceVariant,
            fontSize: 13,
            height: 1.6,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child:
                Text(l.ok, style: AppTheme.appFont(color: AppTheme.primary)),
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
      appBar: AppBar(
        backgroundColor: AppTheme.surface,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          l.retrieveLostFiles,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: ListView(
        children: [
          SettingsTileNav(
            label: l.automaticRetrieval,
            subtitle: l.automaticRetrievalSubtitle,
            onTap: _isScanning ? () {} : _automaticRetrieval,
          ),
          const SettingsDivider(),
          SettingsTileNav(
            label: l.manualRetrieval,
            subtitle: l.manualRetrievalSubtitle,
            onTap: _manualRetrieval,
          ),
          const SettingsDivider(),
          SettingsTileNav(
            label: l.preventingLostFilesHelp,
            subtitle: l.preventingLostFilesSubtitle,
            onTap: _showPreventionHelp,
          ),
          if (_isScanning)
            Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(color: AppTheme.primary),
                    SizedBox(height: 12),
                    Text(
                      l.scanningVaultDir,
                      style: TextStyle(
                          color: AppTheme.onSurfaceVariant, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
