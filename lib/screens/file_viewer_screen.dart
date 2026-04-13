import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/services/analytics_service.dart';
import 'package:calculator_vault/services/file_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';

/// In-app secure file viewer.
///
/// Decrypts vault files on the fly and renders them directly inside the app.
/// No temporary files are written to disk and no external apps are launched,
/// so decrypted content never leaves the process memory.
class FileViewerScreen extends StatefulWidget {
  final VaultFile vaultFile;

  const FileViewerScreen({super.key, required this.vaultFile});

  @override
  State<FileViewerScreen> createState() => _FileViewerScreenState();
}

class _FileViewerScreenState extends State<FileViewerScreen> {
  Uint8List? _decryptedBytes;
  bool _loading = true;
  String? _error;
  late VaultFile _currentFile;

  String get _extension =>
      _currentFile.originalName.split('.').last.toLowerCase();

  // ── File-type sets ────────────────────────────────────────────────────
  static const _imageExts = {'jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp'};
  static const _videoExts = {'mp4', 'mov', 'avi', 'mkv', 'webm'};
  static const _audioExts = {'mp3', 'wav', 'aac', 'flac', 'ogg'};
  static const _textExts = {'txt'};
  static const _docExts = {'pdf', 'doc', 'docx', 'xls', 'xlsx'};
  static const _archiveExts = {'zip', 'rar', '7z'};

  _FileCategory get _category {
    if (_imageExts.contains(_extension)) return _FileCategory.image;
    if (_videoExts.contains(_extension)) return _FileCategory.video;
    if (_audioExts.contains(_extension)) return _FileCategory.audio;
    if (_textExts.contains(_extension)) return _FileCategory.text;
    if (_docExts.contains(_extension)) return _FileCategory.document;
    if (_archiveExts.contains(_extension)) return _FileCategory.archive;
    // Fallback: use vault folder for files without a recognized extension
    if (_currentFile.folder == 'Videos') return _FileCategory.video;
    if (_currentFile.folder == 'Pictures') return _FileCategory.image;
    return _FileCategory.unknown;
  }

  @override
  void initState() {
    super.initState();
    _currentFile = widget.vaultFile;
    AnalyticsService.instance.logScreenView('file_viewer');
    _decrypt();
  }

  Future<void> _decrypt() async {
    try {
      final file = File(_currentFile.vaultPath);
      final encryptedBytes = await file.readAsBytes();
      final decrypted = await FileService.decryptFileAsync(encryptedBytes);
      if (!mounted) return;
      setState(() {
        _decryptedBytes = decrypted;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to decrypt file: $e';
        _loading = false;
      });
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: _buildAppBar(),
      body: _loading
          ? Center(
              child: CircularProgressIndicator(color: AppTheme.primary),
            )
          : _error != null
              ? _buildError()
              : Column(
                  children: [
                    Expanded(child: _buildBody()),
                    _buildInfoBar(),
                  ],
                ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppTheme.surface,
      leading: IconButton(
        icon: Icon(Icons.arrow_back, color: AppTheme.onSurface),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Text(
        _currentFile.originalName,
        style: AppTheme.appFont(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppTheme.onSurface,
        ),
        overflow: TextOverflow.ellipsis,
      ),
      centerTitle: true,
      actions: [
        IconButton(
          icon: Icon(Icons.restore, color: AppTheme.primary),
          onPressed: _restoreToDevice,
          tooltip: AppLocalizations.of(context).restoreToDevice,
        ),
        IconButton(
          icon: Icon(Icons.delete_outline, color: AppTheme.error),
          onPressed: _confirmDelete,
          tooltip: AppLocalizations.of(context).delete,
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  // ── Restore to device ───────────────────────────────────────────────

  Future<void> _restoreToDevice() async {
    final result = await FileService.restoreFileToDevice(_currentFile);
    if (!mounted) return;

    final l = AppLocalizations.of(context);
    if (result != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.fileRestoredToDownloads),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.failedToRestoreFile),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ── Change mode ─────────────────────────────────────────────────────

  Future<void> _showChangeModeDialog() async {
    final l = AppLocalizations.of(context);
    final isEncrypted = _currentFile.mode == 'encryption';
    final newMode = isEncrypted ? 'hidden' : 'encryption';
    final newModeLabel = isEncrypted ? l.hidden : l.encrypted;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          l.changeModeConfirm(newModeLabel),
          style: AppTheme.appFont(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppTheme.onSurface,
          ),
        ),
        content: Text(
          '${_currentFile.originalName}: ${isEncrypted ? l.encrypted : l.hidden} \u2192 $newModeLabel',
          style: AppTheme.appFont(
            fontSize: 13,
            color: AppTheme.onSurfaceVariant,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              l.cancel,
              style: AppTheme.appFont(
                color: AppTheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l.change,
              style: AppTheme.appFont(
                color: AppTheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final updated = await FileService.changeFileMode(_currentFile, newMode);
      if (!mounted) return;
      setState(() {
        _currentFile = updated;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.modeChangedTo(newModeLabel)),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ── Body routing ──────────────────────────────────────────────────────

  Widget _buildBody() {
    final l = AppLocalizations.of(context);
    switch (_category) {
      case _FileCategory.image:
        return _buildImageViewer();
      case _FileCategory.video:
        return _buildPlaceholder(
          icon: Icons.videocam_rounded,
          iconColor: AppTheme.error,
          title: l.videoPreviewUnavailable,
          subtitle: l.videoPreviewMsg,
        );
      case _FileCategory.audio:
        return _buildPlaceholder(
          icon: Icons.music_note_rounded,
          iconColor: AppTheme.tertiary,
          title: l.audioUnavailable,
          subtitle: l.audioUnavailableMsg,
        );
      case _FileCategory.text:
        return _buildTextViewer();
      case _FileCategory.document:
        return _buildPlaceholder(
          icon: _extension == 'pdf'
              ? Icons.picture_as_pdf_rounded
              : Icons.description_rounded,
          iconColor: AppTheme.secondary,
          title: l.docPreviewUnavailable,
          subtitle: l.docPreviewMsg,
        );
      case _FileCategory.archive:
        return _buildPlaceholder(
          icon: Icons.archive_rounded,
          iconColor: AppTheme.secondary,
          title: l.archiveHidden,
          subtitle: l.archiveHiddenMsg,
        );
      case _FileCategory.unknown:
        return _buildPlaceholder(
          icon: Icons.insert_drive_file_rounded,
          iconColor: AppTheme.onSurfaceVariant,
          title: l.previewNotAvailable,
          subtitle: l.previewNotAvailableMsg,
        );
    }
  }

  // ── Image viewer ──────────────────────────────────────────────────────

  Widget _buildImageViewer() {
    return Container(
      color: AppTheme.surfaceContainerLowest,
      child: InteractiveViewer(
        minScale: 0.5,
        maxScale: 5.0,
        child: Center(
          child: Image.memory(
            _decryptedBytes!,
            fit: BoxFit.cover,
            errorBuilder: (_, error, __) {
              final l = AppLocalizations.of(context);
              return _buildPlaceholder(
                icon: Icons.broken_image_rounded,
                iconColor: AppTheme.error,
                title: l.cannotRenderImage,
                subtitle: l.cannotRenderImageMsg,
              );
            },
          ),
        ),
      ),
    );
  }

  // ── Text viewer ───────────────────────────────────────────────────────

  Widget _buildTextViewer() {
    String text;
    try {
      text = utf8.decode(_decryptedBytes!, allowMalformed: true);
    } catch (_) {
      text = String.fromCharCodes(_decryptedBytes!);
    }

    return Container(
      color: AppTheme.surfaceContainerLowest,
      width: double.infinity,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: SelectableText(
          text,
          style: GoogleFonts.firaCode(
            fontSize: 13,
            height: 1.6,
            color: AppTheme.onSurface,
          ),
        ),
      ),
    );
  }

  // ── Placeholder for unsupported types ─────────────────────────────────

  Widget _buildPlaceholder({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: iconColor.withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 44, color: iconColor),
            ),
            const SizedBox(height: 28),
            Text(
              title,
              style: AppTheme.appFont(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppTheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              subtitle,
              style: AppTheme.appFont(
                fontSize: 13,
                height: 1.5,
                color: AppTheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            // File info chip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_currentFile.icon, size: 18, color: AppTheme.onSurfaceVariant),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      _currentFile.originalName,
                      style: AppTheme.appFont(
                        fontSize: 12,
                        color: AppTheme.onSurfaceVariant,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    _currentFile.sizeLabel,
                    style: AppTheme.appFont(
                      fontSize: 12,
                      color: AppTheme.onSurfaceVariant.withAlpha(150),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Bottom info bar ───────────────────────────────────────────────────

  Widget _buildInfoBar() {
    final l = AppLocalizations.of(context);
    final isEncrypted = _currentFile.mode == 'encryption';
    final modeLabel = isEncrypted ? l.encrypted : l.hidden;
    final modeIcon = isEncrypted ? Icons.lock_rounded : Icons.visibility_off_rounded;
    final modeColor = isEncrypted ? AppTheme.primary : AppTheme.tertiary;
    final dateStr = _formatDate(_currentFile.addedAt);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainer,
        border: Border(
          top: BorderSide(color: AppTheme.outlineVariant, width: 0.5),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Filename + size
            Row(
              children: [
                Expanded(
                  child: Text(
                    _currentFile.originalName,
                    style: AppTheme.appFont(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.onSurface,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  _currentFile.sizeLabel,
                  style: AppTheme.appFont(
                    fontSize: 12,
                    color: AppTheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Mode badge (tappable) + date
            Row(
              children: [
                GestureDetector(
                  onTap: _showChangeModeDialog,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: modeColor.withAlpha(25),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(modeIcon, size: 13, color: modeColor),
                        const SizedBox(width: 5),
                        Text(
                          modeLabel,
                          style: AppTheme.appFont(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: modeColor,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.swap_horiz, size: 13, color: modeColor.withAlpha(150)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  dateStr,
                  style: AppTheme.appFont(
                    fontSize: 11,
                    color: AppTheme.onSurfaceVariant.withAlpha(180),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Error state ───────────────────────────────────────────────────────

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.error.withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.error_outline_rounded,
                  size: 40, color: AppTheme.error),
            ),
            const SizedBox(height: 24),
            Text(
              AppLocalizations.of(context).decryptionFailed,
              style: AppTheme.appFont(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppTheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _error ?? 'An unknown error occurred.',
              style: AppTheme.appFont(
                fontSize: 13,
                color: AppTheme.onSurfaceVariant,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // ── Date formatting (avoids intl dependency) ──────────────────────────

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  String _formatDate(DateTime dt) {
    final month = _months[dt.month - 1];
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final amPm = dt.hour < 12 ? 'AM' : 'PM';
    final min = dt.minute.toString().padLeft(2, '0');
    return '$month ${dt.day}, ${dt.year} \u2022 $hour:$min $amPm';
  }

  // ── Delete confirmation ───────────────────────────────────────────────

  Future<void> _confirmDelete() async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded,
                color: AppTheme.error, size: 24),
            const SizedBox(width: 10),
            Text(
              l.deleteFile,
              style: AppTheme.appFont(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.onSurface,
              ),
            ),
          ],
        ),
        content: Text(
          l.moveToRecycleBinFile(_currentFile.originalName),
          style: AppTheme.appFont(
            fontSize: 13,
            color: AppTheme.onSurfaceVariant,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              l.cancel,
              style: AppTheme.appFont(
                  color: AppTheme.onSurfaceVariant, fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l.delete,
              style: AppTheme.appFont(
                  color: AppTheme.error, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      FileService.removeFile(_currentFile);
      if (mounted) Navigator.of(context).pop(true); // true = file was deleted
    }
  }
}

// ── Internal enum ─────────────────────────────────────────────────────────
enum _FileCategory { image, video, audio, text, document, archive, unknown }
