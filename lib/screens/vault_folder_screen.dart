import 'dart:io';
import 'dart:typed_data';

import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/main.dart' show isFakeVaultMode;
import 'package:calculator_vault/screens/file_browser_screen.dart';
import 'package:calculator_vault/screens/media_viewer_screen.dart';
import 'package:calculator_vault/services/analytics_service.dart';
import 'package:calculator_vault/services/file_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';
import 'package:calculator_vault/widgets/choose_folder_dialog.dart';
import 'package:calculator_vault/widgets/sort_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:google_ads_kit/google_ads_kit.dart';
import 'package:intl/intl.dart';
import 'package:calculator_vault/services/vault_path_service.dart';
import 'package:calculator_vault/services/video_thumbnail_service.dart';
import 'package:calculator_vault/services/temp_file_service.dart';
import 'package:share_plus/share_plus.dart';

enum ViewMode { grid, staggeredGrid, list }

/// Shows files inside a vault folder as a grid gallery.
/// Images show thumbnails, other files show type icons.
/// Supports tap-to-view (opens MediaViewer), long-press multi-select, and bulk actions.
class VaultFolderScreen extends StatefulWidget {
  final String folderName;
  final Color folderColor;

  const VaultFolderScreen({
    super.key,
    required this.folderName,
    required this.folderColor,
  });

  @override
  State<VaultFolderScreen> createState() => _VaultFolderScreenState();
}

class _VaultFolderScreenState extends State<VaultFolderScreen>
    with SingleTickerProviderStateMixin {
  final Set<VaultFile> _selectedFiles = {};
  bool _isSelecting = false;

  ViewMode _viewMode = ViewMode.grid;
  SortField _sortField = SortField.addedTime;
  SortDirection _sortDirection = SortDirection.descending;

  // Thumbnail cache: file id -> decrypted bytes
  final Map<String, Uint8List?> _thumbnailCache = {};
  final ScrollController _subfolderScrollController = ScrollController();
  final NativeAdController _nativeAdController = NativeAdController(
    templateType: TemplateType.small,
  );

  List<VaultFile> get _files {
    // Fake vault mode: show no files at all (decoy vault is completely empty)
    if (isFakeVaultMode.value) return [];
    final files = List<VaultFile>.from(
      FileService.getFilesInFolder(widget.folderName),
    );
    sortVaultFiles(files, _sortField, _sortDirection);
    return files;
  }

  List<String> get _subfolders {
    if (isFakeVaultMode.value) return [];
    return FileService.getSubfolders(widget.folderName);
  }

  @override
  void initState() {
    super.initState();
    AnalyticsService.instance.logScreenView('vault_folder');
    AnalyticsService.instance.logFeatureUse(
      'open_vault_folder',
      parameters: {'folder': widget.folderName},
    );
    _nativeAdController.addListener(_onDataChanged);
    _nativeAdController.load();
    FileService.dataVersion.addListener(_onDataChanged);
  }

  @override
  void dispose() {
    _nativeAdController.removeListener(_onDataChanged);
    _nativeAdController.dispose();
    _subfolderScrollController.dispose();
    FileService.dataVersion.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) setState(() {});
  }

  void _enterSelectMode(VaultFile file) {
    setState(() {
      _isSelecting = true;
      _selectedFiles.add(file);
    });
  }

  void _exitSelectMode() {
    setState(() {
      _isSelecting = false;
      _selectedFiles.clear();
    });
  }

  void _toggleSelection(VaultFile file) {
    setState(() {
      if (_selectedFiles.contains(file)) {
        _selectedFiles.remove(file);
        if (_selectedFiles.isEmpty) {
          _exitSelectMode();
        }
      } else {
        _selectedFiles.add(file);
      }
    });
  }

  void _selectAll() {
    setState(() {
      _selectedFiles
        ..clear()
        ..addAll(_files);
    });
  }

  void _openFile(VaultFile file) {
    final files = _files;
    final sameCategory = files
        .where((f) => f.fileCategory == file.fileCategory)
        .toList();
    final viewerFiles = sameCategory.length > 1 ? sameCategory : files;
    final initialIndex = viewerFiles.indexWhere((f) => f.id == file.id);

    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => MediaViewerScreen(
              files: viewerFiles,
              initialIndex: initialIndex >= 0 ? initialIndex : 0,
            ),
          ),
        )
        .then((_) {
          if (mounted) setState(() {});
        });
  }

  Future<void> _addFiles() async {
    String? filterType;
    switch (widget.folderName) {
      case 'Pictures':
        filterType = 'images';
      case 'Videos':
        filterType = 'videos';
      default:
        filterType = null;
    }

    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => FileBrowserScreen(
          preSelectedFolder: widget.folderName,
          filterType: filterType,
        ),
      ),
    );

    if (mounted && result == true) setState(() {});
  }

  Future<void> _showCreateSubfolderDialog() async {
    final l = AppLocalizations.of(context);
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          l.createSubfolder,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: TextStyle(color: AppTheme.onSurface),
          decoration: InputDecoration(
            hintText: l.subfolderName,
            hintStyle: TextStyle(
              color: AppTheme.onSurfaceVariant.withAlpha(120),
            ),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: AppTheme.onSurfaceVariant.withAlpha(80),
              ),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: AppTheme.primary),
            ),
          ),
          onSubmitted: (value) {
            FocusScope.of(ctx).unfocus();
            Navigator.pop(ctx, value);
          },
        ),
        actions: [
          TextButton(
            onPressed: () {
              FocusScope.of(ctx).unfocus();
              Navigator.pop(ctx);
            },
            child: Text(
              l.cancel,
              style: AppTheme.appFont(color: AppTheme.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () {
              FocusScope.of(ctx).unfocus();
              Navigator.pop(ctx, controller.text);
            },
            child: Text(
              l.create,
              style: AppTheme.appFont(color: AppTheme.primary),
            ),
          ),
        ],
      ),
    );

    if (name == null || name.trim().isEmpty || !mounted) return;

    final created = await FileService.createSubfolder(
      widget.folderName,
      name.trim(),
    );
    if (!mounted) return;

    if (created) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.subfolderCreated(name.trim())),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.subfolderAlreadyExists),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _showDeleteSubfolderDialog(String subfolderPath) async {
    final l = AppLocalizations.of(context);
    final displayName = FileService.getFolderDisplayName(subfolderPath);
    final fileCount = FileService.getFolderCount(subfolderPath);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          l.deleteSubfolder,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          fileCount > 0
              ? l.deleteSubfolderWithFiles(displayName, fileCount)
              : l.deleteEmptySubfolderQ(displayName),
          style: TextStyle(color: AppTheme.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              l.cancel,
              style: AppTheme.appFont(color: AppTheme.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l.delete,
              style: AppTheme.appFont(color: AppTheme.error),
            ),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    final deletedCount = await FileService.deleteSubfolder(subfolderPath);
    if (!mounted) return;

    setState(() {});

    final msg = deletedCount > 0
        ? l.subfolderDeletedWithFilesMsg(displayName, deletedCount)
        : l.subfolderDeletedMsg(displayName);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  void _openSubfolder(String subfolderPath) {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => VaultFolderScreen(
              folderName: subfolderPath,
              folderColor: widget.folderColor,
            ),
          ),
        )
        .then((_) {
          if (mounted) setState(() {});
        });
  }

  Future<void> _restoreSelected() async {
    final files = _selectedFiles.toList();
    final count = files.length;
    int successCount = 0;

    for (final file in files) {
      final result = await FileService.restoreFileToDevice(file);
      if (result != null) successCount++;
    }

    if (!mounted) return;

    _exitSelectMode();
    setState(() {});

    final l = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l.filesRestored(successCount, count)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _shareSelected() async {
    final l = AppLocalizations.of(context);
    final files = _selectedFiles.toList();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l.sharingFiles(files.length)),
        behavior: SnackBarBehavior.floating,
      ),
    );

    try {
      final shareDir = await TempFileService.shareDir();
      final xFiles = <XFile>[];

      for (final vf in files) {
        final encrypted = await File(vf.vaultPath).readAsBytes();
        final decrypted = await FileService.decryptFileAsync(encrypted);
        final tempFile = File(
            '${shareDir.path}/${TempFileService.safeName(vf.originalName)}');
        await tempFile.writeAsBytes(decrypted);
        xFiles.add(XFile(tempFile.path));
      }

      await SharePlus.instance.share(ShareParams(files: xFiles));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Share failed: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    _exitSelectMode();
  }

  Future<void> _deleteSelected() async {
    final count = _selectedFiles.length;
    final l = AppLocalizations.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(l.removeFiles, style: TextStyle(color: AppTheme.onSurface)),
        content: Text(
          l.moveToRecycleBinConfirm(count),
          style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              l.cancel,
              style: TextStyle(color: AppTheme.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.remove, style: TextStyle(color: AppTheme.error)),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    final removedFiles = _selectedFiles.toList();
    FileService.removeFiles(removedFiles);

    _exitSelectMode();
    setState(() {});

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l.filesMovedToRecycleBin(count)),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: l.undo,
          textColor: AppTheme.primary,
          onPressed: () {
            for (final file in removedFiles) {
              FileService.restoreFile(file);
            }
            if (mounted) setState(() {});
          },
        ),
      ),
    );
  }

  Future<void> _moveSelected() async {
    final l = AppLocalizations.of(context);
    final destination = await showDialog<String>(
      context: context,
      builder: (_) => const ChooseFolderDialog(),
    );

    if (destination == null || !mounted) return;

    // Handle "New Folder" selection
    String targetFolder = destination;
    if (destination == 'New Folder') {
      final controller = TextEditingController();
      final newName = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppTheme.surfaceContainerHigh,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            l.newFolder,
            style: AppTheme.appFont(
              color: AppTheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: TextStyle(color: AppTheme.onSurface),
            decoration: InputDecoration(
              hintText: l.folderName,
              hintStyle: TextStyle(
                color: AppTheme.onSurfaceVariant.withAlpha(120),
              ),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(
                  color: AppTheme.onSurfaceVariant.withAlpha(80),
                ),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppTheme.primary),
              ),
            ),
            onSubmitted: (value) {
              FocusScope.of(ctx).unfocus();
              Navigator.pop(ctx, value);
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                FocusScope.of(ctx).unfocus();
                Navigator.pop(ctx);
              },
              child: Text(
                l.cancel,
                style: AppTheme.appFont(color: AppTheme.onSurfaceVariant),
              ),
            ),
            TextButton(
              onPressed: () {
                FocusScope.of(ctx).unfocus();
                Navigator.pop(ctx, controller.text);
              },
              child: Text(
                l.create,
                style: AppTheme.appFont(color: AppTheme.primary),
              ),
            ),
          ],
        ),
      );

      if (newName == null || newName.trim().isEmpty || !mounted) return;
      await FileService.createFolder(newName.trim());
      if (!mounted) return;
      targetFolder = newName.trim();
    }

    if (targetFolder == widget.folderName) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.filesAlreadyInFolder),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final files = _selectedFiles.toList();
    final count = files.length;

    for (final file in files) {
      await FileService.moveFileToFolder(file, targetFolder);
    }

    if (!mounted) return;

    _exitSelectMode();
    setState(() {});

    final displayName = FileService.getFolderDisplayName(targetFolder);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$count ${l.filesUnit} ${l.movedToFolder(displayName)}'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Directory for persisted video thumbnail cache.
  static Directory? _thumbCacheDir;

  /// Get (or create) the on-disk thumbnail cache directory.
  static Future<Directory> _getThumbCacheDir() async {
    if (_thumbCacheDir != null) return _thumbCacheDir!;
    final vaultDir = await VaultPathService.getVaultDir();
    final dir = Directory('${vaultDir.path}/.thumbs');
    if (!await dir.exists()) await dir.create(recursive: true);
    _thumbCacheDir = dir;
    return dir;
  }

  /// Decrypt image bytes for thumbnail (cached).
  /// Video thumbnails are persisted to disk so they only need to be generated
  /// once (decrypting + writing a full video just to extract a frame is slow).
  Future<Uint8List?> _getThumbnail(VaultFile file) async {
    if (_thumbnailCache.containsKey(file.id)) {
      return _thumbnailCache[file.id];
    }
    try {
      final f = File(file.vaultPath);
      if (!await f.exists()) {
        _thumbnailCache[file.id] = null;
        return null;
      }

      if (file.isVideo) {
        // Check for a persisted thumbnail first
        final cacheDir = await _getThumbCacheDir();
        final cachedThumb = File('${cacheDir.path}/${file.id}.jpg');
        if (await cachedThumb.exists()) {
          final bytes = await cachedThumb.readAsBytes();
          _thumbnailCache[file.id] = bytes;
          return bytes;
        }

        // No cached thumbnail — decrypt full video, extract frame, persist
        final encrypted = await f.readAsBytes();
        final decrypted = await FileService.decryptFileAsync(encrypted);
        final tempDir = await TempFileService.plainDir();
        final nameParts = file.originalName.split('.');
        final ext = nameParts.length > 1 ? nameParts.last : 'mp4';
        final tempFile = File('${tempDir.path}/thumb_${file.id}.$ext');
        await tempFile.writeAsBytes(decrypted);
        try {
          final thumbnail = await VideoThumbnailService.generate(
            videoPath: tempFile.path,
          );
          if (thumbnail != null) {
            // Persist to disk so next time is instant
            await cachedThumb.writeAsBytes(thumbnail);
          }
          _thumbnailCache[file.id] = thumbnail;
          return thumbnail;
        } finally {
          try {
            await tempFile.delete();
          } catch (_) {}
        }
      }

      if (file.isImage) {
        final encrypted = await f.readAsBytes();
        final decrypted = await FileService.decryptFileAsync(encrypted);
        _thumbnailCache[file.id] = decrypted;
        return decrypted;
      }

      _thumbnailCache[file.id] = null;
      return null;
    } catch (_) {
      _thumbnailCache[file.id] = null;
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return PopScope(
      canPop: !_isSelecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isSelecting) {
          _exitSelectMode();
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.surface,
        appBar: _buildAppBar(),
        body: Column(
          children: [
            Expanded(
              child: _files.isEmpty && _subfolders.isEmpty
                  ? _buildEmptyState()
                  : _buildBody(),
            ),
            NativeAdWidget(
              controller: _nativeAdController,
              collapsible: false,
            ),
          ],
        ),
        floatingActionButton: _isSelecting
            ? null
            : GoogleAds.isEnabled && !_nativeAdController.hasError
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 120),
                    child: FloatingActionButton(
                      backgroundColor: widget.folderColor,
                      onPressed: _addFiles,
                      child: const Icon(Icons.add, color: Colors.white),
                    ),
                  )
                : FloatingActionButton(
                    backgroundColor: widget.folderColor,
                    onPressed: _addFiles,
                    child: const Icon(Icons.add, color: Colors.white),
                  ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    final l = AppLocalizations.of(context);
    if (_isSelecting) {
      return AppBar(
        backgroundColor: AppTheme.surface,
        leading: IconButton(
          icon: Icon(Icons.close, color: AppTheme.onSurface),
          onPressed: _exitSelectMode,
        ),
        title: Text(
          '${_selectedFiles.length} ${l.selected}',
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.restore, color: AppTheme.primary),
            tooltip: l.restore,
            onPressed: _selectedFiles.isEmpty ? null : _restoreSelected,
          ),
          IconButton(
            icon: Icon(Icons.share, color: AppTheme.primary),
            tooltip: l.share,
            onPressed: _selectedFiles.isEmpty ? null : _shareSelected,
          ),
          IconButton(
            icon: Icon(Icons.drive_file_move_outline, color: AppTheme.primary),
            tooltip: l.move,
            onPressed: _selectedFiles.isEmpty ? null : _moveSelected,
          ),
          IconButton(
            icon: Icon(Icons.delete_outline, color: AppTheme.error),
            tooltip: l.delete,
            onPressed: _selectedFiles.isEmpty ? null : _deleteSelected,
          ),
          TextButton(
            onPressed: _selectAll,
            child: Text(
              l.selectAll,
              style: AppTheme.appFont(
                color: AppTheme.primary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
      );
    }

    return AppBar(
      backgroundColor: AppTheme.surface,
      leading: IconButton(
        icon: Icon(Icons.arrow_back, color: AppTheme.onSurface),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Text(
        FileService.getFolderDisplayName(widget.folderName),
        style: AppTheme.appFont(
          color: AppTheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
      ),
      actions: [
        Center(
          child: Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: widget.folderColor.withAlpha(40),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${_files.length} ${l.filesUnit}',
              style: AppTheme.appFont(
                color: widget.folderColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        PopupMenuButton<String>(
          icon: Icon(Icons.more_vert, color: AppTheme.onSurface),
          color: AppTheme.surfaceContainerHigh,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          onSelected: (value) {
            if (value == 'view_mode') {
              setState(() {
                switch (_viewMode) {
                  case ViewMode.grid:
                    _viewMode = ViewMode.staggeredGrid;
                  case ViewMode.staggeredGrid:
                    _viewMode = ViewMode.list;
                  case ViewMode.list:
                    _viewMode = ViewMode.grid;
                }
              });
            } else if (value == 'sort') {
              _showSortSheet();
            } else if (value == 'create_subfolder') {
              _showCreateSubfolderDialog();
            }
          },
          itemBuilder: (_) {
            final l2 = AppLocalizations.of(context);
            final String viewLabel;
            final IconData viewIcon;
            switch (_viewMode) {
              case ViewMode.grid:
                viewLabel = l2.staggeredGridView;
                viewIcon = Icons.dashboard;
              case ViewMode.staggeredGrid:
                viewLabel = l2.listView;
                viewIcon = Icons.view_list;
              case ViewMode.list:
                viewLabel = l2.gridView;
                viewIcon = Icons.grid_view;
            }
            return [
              PopupMenuItem(
                value: 'view_mode',
                child: Row(
                  children: [
                    Icon(viewIcon, color: AppTheme.onSurface, size: 20),
                    const SizedBox(width: 12),
                    Text(
                      viewLabel,
                      style: TextStyle(color: AppTheme.onSurface),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'sort',
                child: Row(
                  children: [
                    Icon(Icons.sort, color: AppTheme.onSurface, size: 20),
                    const SizedBox(width: 12),
                    Text(
                      AppLocalizations.of(context).sort,
                      style: TextStyle(color: AppTheme.onSurface),
                    ),
                  ],
                ),
              ),
              if (!isFakeVaultMode.value)
                PopupMenuItem(
                  value: 'create_subfolder',
                  child: Row(
                    children: [
                      Icon(
                        Icons.create_new_folder_outlined,
                        color: AppTheme.onSurface,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        l2.createSubfolder,
                        style: TextStyle(color: AppTheme.onSurface),
                      ),
                    ],
                  ),
                ),
            ];
          },
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    final l = AppLocalizations.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.folderColor.withAlpha(20),
            ),
            child: Icon(
              _iconForFolder(widget.folderName),
              size: 48,
              color: widget.folderColor.withAlpha(120),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            l.noFilesIn(widget.folderName),
            style: AppTheme.appFont(
              color: AppTheme.onSurface,
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l.tapToPickFiles,
            style: AppTheme.appFont(
              color: AppTheme.onSurfaceVariant,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubfolderSection() {
    final subfolders = _subfolders;
    if (subfolders.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 52,
      child: Scrollbar(
        controller: _subfolderScrollController,
        thumbVisibility: true,
        child: ListView.separated(
          controller: _subfolderScrollController,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemCount: subfolders.length,
          itemBuilder: (context, index) {
            final path = subfolders[index];
            final displayName = FileService.getFolderDisplayName(path);
            final count = FileService.getFolderCount(path);
            return GestureDetector(
              onTap: () => _openSubfolder(path),
              onLongPress: () => _showDeleteSubfolderDialog(path),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: widget.folderColor.withAlpha(25),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: widget.folderColor.withAlpha(60)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.folder, size: 20, color: widget.folderColor),
                    const SizedBox(width: 8),
                    Text(
                      displayName,
                      style: AppTheme.appFont(
                        color: AppTheme.onSurface,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (count > 0) ...[
                      const SizedBox(width: 6),
                      Text(
                        '($count)',
                        style: AppTheme.appFont(
                          color: AppTheme.onSurfaceVariant,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBody() {
    final subfolderWidget = _buildSubfolderSection();
    final hasSubfolders = _subfolders.isNotEmpty;

    Widget fileView;
    switch (_viewMode) {
      case ViewMode.grid:
        fileView = _buildGridView();
      case ViewMode.staggeredGrid:
        fileView = _buildStaggeredGridView();
      case ViewMode.list:
        fileView = _buildListView();
    }

    if (!hasSubfolders) return fileView;

    // If we have subfolders but no files, just show subfolders
    if (_files.isEmpty) {
      return SingleChildScrollView(child: subfolderWidget);
    }

    return Column(
      children: [
        subfolderWidget,
        Expanded(child: fileView),
      ],
    );
  }

  Widget _buildGridView() {
    return GridView.builder(
      padding: const EdgeInsets.all(4),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
        childAspectRatio: 0.75,
      ),
      itemCount: _files.length,
      itemBuilder: (context, index) {
        final file = _files[index];
        final isSelected = _selectedFiles.contains(file);
        return _GridImageItem(
          key: ValueKey(file.id),
          file: file,
          color: widget.folderColor,
          isSelecting: _isSelecting,
          isSelected: isSelected,
          thumbnailFuture: (file.isImage || file.isVideo)
              ? _getThumbnail(file)
              : null,
          onTap: () {
            if (_isSelecting) {
              _toggleSelection(file);
            } else {
              _openFile(file);
            }
          },
          onLongPress: () {
            if (!_isSelecting) _enterSelectMode(file);
          },
        );
      },
    );
  }

  Widget _buildStaggeredGridView() {
    return MasonryGridView.count(
      padding: const EdgeInsets.all(4),
      crossAxisCount: 2,
      mainAxisSpacing: 4,
      crossAxisSpacing: 4,
      itemCount: _files.length,
      itemBuilder: (context, index) {
        final file = _files[index];
        final isSelected = _selectedFiles.contains(file);
        // Vary height for masonry effect
        final height = (index % 3 == 0) ? 250.0 : 180.0;
        return _GridImageItem(
          key: ValueKey(file.id),
          file: file,
          color: widget.folderColor,
          isSelecting: _isSelecting,
          isSelected: isSelected,
          thumbnailFuture: (file.isImage || file.isVideo)
              ? _getThumbnail(file)
              : null,
          fixedHeight: height,
          onTap: () {
            if (_isSelecting) {
              _toggleSelection(file);
            } else {
              _openFile(file);
            }
          },
          onLongPress: () {
            if (!_isSelecting) _enterSelectMode(file);
          },
        );
      },
    );
  }

  Widget _buildListView() {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      itemCount: _files.length,
      separatorBuilder: (_, __) =>
          Divider(height: 1, color: AppTheme.surfaceContainerHigh),
      itemBuilder: (context, index) {
        final file = _files[index];
        final isSelected = _selectedFiles.contains(file);
        return _ListItem(
          key: ValueKey(file.id),
          file: file,
          color: widget.folderColor,
          isSelecting: _isSelecting,
          isSelected: isSelected,
          thumbnailFuture: (file.isImage || file.isVideo)
              ? _getThumbnail(file)
              : null,
          onTap: () {
            if (_isSelecting) {
              _toggleSelection(file);
            } else {
              _openFile(file);
            }
          },
          onLongPress: () {
            if (!_isSelecting) _enterSelectMode(file);
          },
        );
      },
    );
  }

  void _showSortSheet() {
    showSortSheet(
      context: context,
      currentField: _sortField,
      currentDirection: _sortDirection,
      onChanged: (field, direction) {
        setState(() {
          _sortField = field;
          _sortDirection = direction;
        });
      },
    );
  }

  IconData _iconForFolder(String name) {
    switch (name) {
      case 'Pictures':
        return Icons.photo_library;
      case 'Videos':
        return Icons.video_library;
      default:
        return Icons.folder_open;
    }
  }
}

// ── Grid Image Item (for Grid & Staggered Grid — thumbnail only) ────────────

class _GridImageItem extends StatelessWidget {
  final VaultFile file;
  final Color color;
  final bool isSelecting;
  final bool isSelected;
  final Future<Uint8List?>? thumbnailFuture;
  final double? fixedHeight;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _GridImageItem({
    super.key,
    required this.file,
    required this.color,
    required this.isSelecting,
    required this.isSelected,
    required this.thumbnailFuture,
    this.fixedHeight,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final content = ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: double.infinity,
        height: fixedHeight,
        child: _buildThumbnail(),
      ),
    );

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: isSelected
              ? Border.all(color: AppTheme.primary, width: 2.5)
              : null,
        ),
        child: Stack(
          children: [
            content,
            // File name label at bottom
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(8),
                  ),
                  gradient: const LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Colors.black87, Colors.transparent],
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(6, 16, 6, 4),
                child: Text(
                  file.originalName,
                  style: AppTheme.appFont(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            if (isSelecting)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected
                        ? AppTheme.primary
                        : Colors.black.withAlpha(120),
                    border: Border.all(
                      color: isSelected
                          ? AppTheme.primary
                          : Colors.white.withAlpha(180),
                      width: 2,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(Icons.check, size: 16, color: Colors.black)
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbnail() {
    if ((file.isImage || file.isVideo) && thumbnailFuture != null) {
      return FutureBuilder<Uint8List?>(
        future: thumbnailFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Container(
              color: AppTheme.surfaceContainerHigh,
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
          if (snapshot.hasData && snapshot.data != null) {
            final image = Image.memory(
              snapshot.data!,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _buildIconThumbnail(),
            );
            if (file.isImage) {
              return Hero(tag: 'vault_file_${file.id}', child: image);
            }
            // Video: show thumbnail with play icon overlay
            return Stack(
              fit: StackFit.expand,
              children: [
                image,
                Center(
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.black.withAlpha(120),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.play_arrow,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
              ],
            );
          }
          return _buildIconThumbnail();
        },
      );
    }
    return _buildIconThumbnail();
  }

  Widget _buildIconThumbnail() {
    return Container(
      color: color.withAlpha(15),
      child: Center(
        child: Icon(file.icon, color: color.withAlpha(180), size: 36),
      ),
    );
  }
}

// ── List Item ────────────────────────────────────────────────────────────────

class _ListItem extends StatelessWidget {
  final VaultFile file;
  final Color color;
  final bool isSelecting;
  final bool isSelected;
  final Future<Uint8List?>? thumbnailFuture;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _ListItem({
    super.key,
    required this.file,
    required this.color,
    required this.isSelecting,
    required this.isSelected,
    required this.thumbnailFuture,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        color: isSelected ? AppTheme.primary.withAlpha(25) : null,
        child: Row(
          children: [
            // Selection checkbox
            if (isSelecting)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected ? AppTheme.primary : Colors.transparent,
                    border: Border.all(
                      color: isSelected
                          ? AppTheme.primary
                          : AppTheme.onSurfaceVariant,
                      width: 2,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(Icons.check, size: 14, color: Colors.black)
                      : null,
                ),
              ),
            // Thumbnail
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(width: 52, height: 52, child: _buildThumbnail()),
            ),
            const SizedBox(width: 12),
            // File name + created date
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    file.originalName,
                    style: AppTheme.appFont(
                      color: AppTheme.onSurface,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    DateFormat('MMM d, yyyy').format(file.addedAt),
                    style: AppTheme.appFont(
                      color: AppTheme.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            // File size
            Text(
              file.sizeLabel,
              style: AppTheme.appFont(
                color: AppTheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbnail() {
    if ((file.isImage || file.isVideo) && thumbnailFuture != null) {
      return FutureBuilder<Uint8List?>(
        future: thumbnailFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Container(
              color: AppTheme.surfaceContainerHigh,
              child: Center(
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppTheme.primary,
                  ),
                ),
              ),
            );
          }
          if (snapshot.hasData && snapshot.data != null) {
            final image = Image.memory(
              snapshot.data!,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _buildIconThumbnail(),
            );
            if (file.isVideo) {
              return Stack(
                fit: StackFit.expand,
                children: [
                  image,
                  Center(
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(120),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_arrow,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              );
            }
            return image;
          }
          return _buildIconThumbnail();
        },
      );
    }
    return _buildIconThumbnail();
  }

  Widget _buildIconThumbnail() {
    return Container(
      color: color.withAlpha(15),
      child: Center(
        child: Icon(file.icon, color: color.withAlpha(180), size: 24),
      ),
    );
  }
}
