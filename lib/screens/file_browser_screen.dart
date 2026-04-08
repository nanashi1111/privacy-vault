import 'dart:io';
import 'dart:typed_data';

import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/services/analytics_service.dart';
import 'package:calculator_vault/services/crypto_service.dart';
import 'package:calculator_vault/services/file_service.dart';
import 'package:calculator_vault/services/media_service.dart';
import 'package:calculator_vault/services/vault_path_service.dart';
import 'package:calculator_vault/services/video_thumbnail_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';
import 'package:calculator_vault/widgets/choose_folder_dialog.dart';
import 'package:calculator_vault/widgets/encryption_mode_dialog.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

/// In-app media browser that shows images, videos, and audio from device
/// storage. Users select files here to move into the vault.
///
/// When [preSelectedFolder] is set (e.g. coming from a folder screen),
/// the folder selection dialog is skipped.
class FileBrowserScreen extends StatefulWidget {
  final String? preSelectedFolder;
  final String? filterType; // 'images', 'videos', 'audio', or null for all

  const FileBrowserScreen({super.key, this.preSelectedFolder, this.filterType});

  @override
  State<FileBrowserScreen> createState() => _FileBrowserScreenState();
}

class _FileBrowserScreenState extends State<FileBrowserScreen> {
  List<DeviceMediaFile> _allFiles = [];
  final Set<DeviceMediaFile> _selected = {};
  bool _loading = true;
  bool _processing = false;
  int _processedCount = 0;
  int _totalToProcess = 0;
  String _activeFilter = 'all';

  // Video thumbnail cache: path -> thumbnail bytes
  final Map<String, Uint8List?> _videoThumbnailCache = {};

  Future<Uint8List?> _getVideoThumbnail(String path) async {
    if (_videoThumbnailCache.containsKey(path)) {
      return _videoThumbnailCache[path];
    }
    final thumbnail = await VideoThumbnailService.generate(videoPath: path);
    _videoThumbnailCache[path] = thumbnail;
    return thumbnail;
  }

  static const _filters = ['all', 'image', 'video', 'audio'];

  Map<String, String> _filterLabels(AppLocalizations l) => {
    'all': l.filterAll,
    'image': l.filterImages,
    'video': l.filterVideos,
    'audio': l.filterAudio,
  };

  List<DeviceMediaFile> get _filteredFiles {
    if (_activeFilter == 'all') return _allFiles;
    return _allFiles.where((f) => f.mediaType == _activeFilter).toList();
  }

  @override
  void initState() {
    super.initState();
    // Map filterType param to internal filter key
    if (widget.filterType == 'images') {
      _activeFilter = 'image';
    } else if (widget.filterType == 'videos') {
      _activeFilter = 'video';
    } else if (widget.filterType == 'audio') {
      _activeFilter = 'audio';
    }
    AnalyticsService.instance.logScreenView(
      'file_browser_${widget.filterType ?? 'all'}',
    );
    _loadFiles();
  }

  Future<void> _loadFiles() async {
    final files = await MediaService.getMediaFiles(type: 'all');
    if (!mounted) return;
    setState(() {
      _allFiles = files;
      _loading = false;
    });
  }

  void _toggleSelection(DeviceMediaFile file) {
    setState(() {
      if (_selected.contains(file)) {
        _selected.remove(file);
      } else {
        _selected.add(file);
      }
    });
  }

  void _selectAll() {
    setState(() {
      _selected
        ..clear()
        ..addAll(_filteredFiles);
    });
  }

  void _clearSelection() {
    setState(() => _selected.clear());
  }

  Future<void> _moveToVault() async {
    if (_selected.isEmpty) return;

    if (!CryptoService.isUnlocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vault is locked. Please re-enter your PIN.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // 1. Choose folder (skip if pre-selected)
    String? folder = widget.preSelectedFolder;
    if (folder == null) {
      if (!mounted) return;
      folder = await showDialog<String>(
        context: context,
        builder: (_) => const ChooseFolderDialog(),
      );
      if (!mounted || folder == null) return;
    }

    // 2. Choose encryption mode
    final mode = await showDialog<String>(
      context: context,
      builder: (_) => const EncryptionModeDialog(),
    );
    if (!mounted || mode == null) return;

    // 3. Process files
    setState(() {
      _processing = true;
      _processedCount = 0;
      _totalToProcess = _selected.length;
    });

    final ({List<VaultFile> files, int deleteFailures}) result;
    try {
      result = await FileService.processFromPaths(
        mediaFiles: _selected.toList(),
        folder: folder,
        mode: mode,
        onProgress: (processed, total) {
          if (mounted) {
            setState(() {
              _processedCount = processed;
              _totalToProcess = total;
            });
          }
        },
      );
    } on VaultStorageException {
      if (!mounted) return;
      setState(() => _processing = false);
      _showStoragePermissionDialog();
      return;
    } on VaultLockedException {
      if (!mounted) return;
      setState(() => _processing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vault was locked during the operation. '
              'Please re-enter your PIN.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (!mounted) return;
    setState(() => _processing = false);

    final count = result.files.length;
    final modeLabel = mode == 'encryption' ? 'encrypted' : 'hidden';
    String message = '$count file(s) $modeLabel → $folder';
    if (result.deleteFailures > 0) {
      message +=
          '\n${result.deleteFailures} original(s) could not be auto-deleted. '
          'Please remove them manually from your gallery.';
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: Duration(seconds: result.deleteFailures > 0 ? 6 : 3),
        behavior: SnackBarBehavior.floating,
      ),
    );

    // Refresh list and clear selection
    _selected.clear();
    await _loadFiles();

    // Pop with true so calling screen refreshes
    if (mounted) Navigator.of(context).pop(true);
  }

  void _showStoragePermissionDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        title: Text(
          'Storage permission needed',
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          'The vault needs "All files access" to save your media securely. '
          'Please enable it in system settings.',
          style: AppTheme.appFont(color: AppTheme.onSurfaceVariant, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel',
                style: AppTheme.appFont(color: AppTheme.onSurfaceVariant)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              openAppSettings();
            },
            child: Text(
              'Open settings',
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
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: _buildAppBar(),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : _processing
          ? _buildProcessing()
          : Column(
              children: [
                _buildFilterBar(),
                Expanded(
                  child: _filteredFiles.isEmpty ? _buildEmpty() : _buildGrid(),
                ),
                if (_selected.isNotEmpty) _buildBottomBar(),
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
        _selected.isEmpty ? 'Select Files' : '${_selected.length} selected',
        style: AppTheme.appFont(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppTheme.onSurface,
        ),
      ),
      actions: [
        if (_selected.isNotEmpty) ...[
          TextButton(
            onPressed: _clearSelection,
            child: Text(
              'Clear',
              style: AppTheme.appFont(
                color: AppTheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          TextButton(
            onPressed: _selectAll,
            child: Text(
              'All',
              style: AppTheme.appFont(
                color: AppTheme.primary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildFilterBar() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: _filters.map((filter) {
          final isActive = _activeFilter == filter;
          final count = filter == 'all'
              ? _allFiles.length
              : _allFiles.where((f) => f.mediaType == filter).length;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              selected: isActive,
              label: Text(
                '${_filterLabels(AppLocalizations.of(context))[filter]} ($count)',
                style: AppTheme.appFont(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isActive ? AppTheme.surface : AppTheme.onSurface,
                ),
              ),
              selectedColor: AppTheme.primary,
              backgroundColor: AppTheme.surfaceContainer,
              checkmarkColor: AppTheme.surface,
              side: BorderSide.none,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              onSelected: (_) => setState(() => _activeFilter = filter),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildGrid() {
    final files = _filteredFiles;
    return GridView.builder(
      padding: const EdgeInsets.all(2),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 2,
        crossAxisSpacing: 2,
        childAspectRatio: 0.75,
      ),
      itemCount: files.length,
      itemBuilder: (context, index) => _buildGridItem(files[index]),
    );
  }

  Widget _buildGridItem(DeviceMediaFile file) {
    final isSelected = _selected.contains(file);
    return GestureDetector(
      onTap: () => _toggleSelection(file),
      child: Container(
        color: const Color(0xFF1A2A3A),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Content
            if (file.isImage)
              Image.file(
                File(file.path),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _iconPlaceholder(file),
              )
            else if (file.isVideo)
              FutureBuilder<Uint8List?>(
                future: _getVideoThumbnail(file.path),
                builder: (context, snapshot) {
                  if (snapshot.hasData && snapshot.data != null) {
                    return Image.memory(
                      snapshot.data!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _iconPlaceholder(file),
                    );
                  }
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Container(
                      color: const Color(0xFF1A2A3A),
                      child: Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppTheme.primary,
                          ),
                        ),
                      ),
                    );
                  }
                  return _iconPlaceholder(file);
                },
              )
            else
              _iconPlaceholder(file),

            // Selection overlay
            if (isSelected) Container(color: AppTheme.primary.withAlpha(60)),

            // Video duration indicator
            if (file.isVideo)
              Positioned(
                bottom: 4,
                left: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Icon(
                    Icons.play_arrow,
                    color: Colors.white,
                    size: 14,
                  ),
                ),
              ),

            // Filename at bottom for non-image files
            if (!file.isImage)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  color: Colors.black54,
                  child: Text(
                    file.name,
                    style: const TextStyle(color: Colors.white, fontSize: 9),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),

            // Selection circle
            Positioned(
              top: 4,
              right: 4,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected
                      ? AppTheme.primary
                      : Colors.black.withAlpha(100),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: isSelected
                    ? const Icon(Icons.check, color: Colors.white, size: 16)
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _iconPlaceholder(DeviceMediaFile file) {
    final Color bgColor;
    final IconData icon;
    if (file.isVideo) {
      bgColor = const Color(0xFF1A2A3A);
      icon = Icons.videocam;
    } else if (file.isAudio) {
      bgColor = const Color(0xFF1A2A1A);
      icon = Icons.music_note;
    } else {
      bgColor = AppTheme.surfaceContainer;
      icon = Icons.insert_drive_file;
    }

    return Container(
      color: bgColor,
      child: Center(
        child: Icon(icon, color: AppTheme.onSurfaceVariant, size: 32),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainer,
        border: Border(
          top: BorderSide(color: AppTheme.outlineVariant, width: 0.5),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Text(
                '${_selected.length} file(s) selected',
                style: AppTheme.appFont(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.onSurface,
                ),
              ),
            ),
            ElevatedButton.icon(
              onPressed: _moveToVault,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
              ),
              icon: const Icon(Icons.lock, size: 18),
              label: Text(
                'Move to Vault',
                style: AppTheme.appFont(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.primary.withAlpha(20),
            ),
            child: Icon(
              Icons.photo_library_outlined,
              size: 40,
              color: AppTheme.primary.withAlpha(120),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No files found',
            style: AppTheme.appFont(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: AppTheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'No media files on your device',
            style: AppTheme.appFont(
              fontSize: 13,
              color: AppTheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProcessing() {
    final progress = _totalToProcess > 0
        ? _processedCount / _totalToProcess
        : 0.0;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppTheme.primary),
            const SizedBox(height: 24),
            Text(
              'Encrypting file $_processedCount of $_totalToProcess...',
              style: AppTheme.appFont(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: AppTheme.onSurface,
              ),
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 4,
                backgroundColor: AppTheme.surfaceContainerHigh,
                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primary),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Files will be removed from your device',
              style: AppTheme.appFont(
                fontSize: 13,
                color: AppTheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
