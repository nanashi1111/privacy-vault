import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/services/file_service.dart';
import 'package:calculator_vault/services/media_service.dart';
import 'package:calculator_vault/services/settings_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';
import 'settings_widgets.dart';

/// Private Camera settings screen.
/// Captures photos/videos directly into the vault using the device camera.
class PrivateCameraScreen extends StatefulWidget {
  const PrivateCameraScreen({super.key});

  @override
  State<PrivateCameraScreen> createState() => _PrivateCameraScreenState();
}

class _PrivateCameraScreenState extends State<PrivateCameraScreen> {
  final _picker = ImagePicker();

  String get _quality => SettingsService.getString('cameraQuality');
  String get _saveLocation => SettingsService.getString('cameraSaveLocation');

  Future<void> _takePhoto() async {
    final quality = _qualityToInt(_quality);
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: quality,
      );
      if (photo == null || !mounted) return;
      await _processCapture(photo);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).cameraError('$e')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _recordVideo() async {
    try {
      final video = await _picker.pickVideo(
        source: ImageSource.camera,
        maxDuration: const Duration(minutes: 10),
      );
      if (video == null || !mounted) return;
      await _processCapture(video);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).cameraError('$e')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _processCapture(XFile file) async {
    final sourceFile = File(file.path);
    if (!await sourceFile.exists()) return;

    final stat = await sourceFile.stat();
    final mode = SettingsService.getString('encryptionMode');
    final effectiveMode =
        (mode == 'Always Ask') ? 'encryption' : mode.toLowerCase();

    final folder = _saveLocation;

    // Use DeviceMediaFile-like approach via processFromPaths
    final result = await FileService.processFromPaths(
      mediaFiles: [
        DeviceMediaFile(
          id: 0,
          path: file.path,
          name: file.name,
          size: stat.size,
          date: DateTime.now().millisecondsSinceEpoch ~/ 1000,
          mimeType: '',
          mediaType: 'image',
        ),
      ],
      folder: folder,
      mode: effectiveMode,
    );

    if (!mounted) return;

    final l = AppLocalizations.of(context);
    final count = result.files.length;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          count > 0
              ? l.capturedAndSaved(folder)
              : l.failedToSaveCapture,
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  int _qualityToInt(String quality) {
    switch (quality) {
      case 'Low':
        return 30;
      case 'Medium':
        return 60;
      case 'High':
        return 85;
      case 'Maximum':
        return 100;
      default:
        return 85;
    }
  }

  Future<void> _showQualityDialog() async {
    final l = AppLocalizations.of(context);
    final options = [l.low, l.medium, l.high, l.maximum];
    final result = await showRadioDialog<String>(
      context: context,
      title: l.photoQuality,
      items: options.map((o) => RadioItem(value: o, label: o)).toList(),
      current: _quality,
    );
    if (result != null) {
      await SettingsService.set('cameraQuality', result);
      setState(() {});
    }
  }

  Future<void> _showSaveLocationDialog() async {
    final l = AppLocalizations.of(context);
    final folders = FileService.getAllFolders();
    final result = await showRadioDialog<String>(
      context: context,
      title: l.saveLocation,
      items: folders.map((f) => RadioItem(value: f, label: f)).toList(),
      current: _saveLocation,
    );
    if (result != null) {
      await SettingsService.set('cameraSaveLocation', result);
      setState(() {});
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
          l.privateCamera,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Column(
        children: [
          // Info banner
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.surfaceContainer,
                borderRadius: BorderRadius.circular(12),
                border: Border(
                  left: BorderSide(color: AppTheme.primary, width: 3.5),
                ),
              ),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline,
                      size: 20, color: AppTheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l.privateCameraDesc,
                      style: AppTheme.appFont(
                        fontSize: 13,
                        color: AppTheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Options
          SettingsTileNav(
            label: l.takePhoto,
            subtitle: l.takePhotoSubtitle,
            onTap: _takePhoto,
          ),
          const SettingsDivider(),
          SettingsTileNav(
            label: l.recordVideo,
            subtitle: l.recordVideoSubtitle,
            onTap: _recordVideo,
          ),
          const SettingsDivider(),
          SettingsTileNav(
            label: l.photoQuality,
            subtitle: l.setDefaultQuality,
            trailing: _quality,
            onTap: _showQualityDialog,
          ),
          const SettingsDivider(),
          SettingsTileNav(
            label: l.saveLocation,
            subtitle: l.chooseSaveFolder,
            trailing: _saveLocation,
            onTap: _showSaveLocationDialog,
          ),
        ],
      ),
    );
  }
}
