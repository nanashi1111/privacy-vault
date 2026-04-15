import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/services/analytics_service.dart';
import 'package:calculator_vault/services/file_service.dart';
import 'package:calculator_vault/services/settings_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';
import 'package:calculator_vault/widgets/choose_folder_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:calculator_vault/services/temp_file_service.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Full-screen media viewer with swipe navigation, hide UI toggle,
/// bottom action bar, info screen, and three-dot menu.
class MediaViewerScreen extends StatefulWidget {
  final List<VaultFile> files;
  final int initialIndex;

  const MediaViewerScreen({
    super.key,
    required this.files,
    required this.initialIndex,
  });

  @override
  State<MediaViewerScreen> createState() => _MediaViewerScreenState();
}

class _MediaViewerScreenState extends State<MediaViewerScreen>
    with TickerProviderStateMixin {
  late PageController _pageController;
  late int _currentIndex;
  late List<VaultFile> _files;
  bool _showUI = true;

  // Decrypted bytes cache (images only — videos are written to temp files)
  final Map<String, Uint8List?> _cache = {};

  // Pre-resolved futures to avoid re-creating on every build
  final Map<String, Future<Uint8List?>> _decryptFutures = {};

  // Slideshow state
  bool _slideshowActive = false;
  Timer? _slideshowTimer;
  final math.Random _random = math.Random();

  @override
  void initState() {
    super.initState();
    _files = List.from(widget.files);
    _currentIndex = widget.initialIndex.clamp(0, _files.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
    AnalyticsService.instance.logScreenView('media_viewer');
  }

  @override
  void dispose() {
    _stopSlideshow();
    _pageController.dispose();
    super.dispose();
  }

  // ── Slideshow ───────────────────────────────────────────────────────

  void _toggleSlideshow() {
    if (_slideshowActive) {
      _stopSlideshow();
    } else {
      _startSlideshow();
    }
  }

  void _startSlideshow() {
    if (_files.length <= 1) return;
    final interval = SettingsService.getInt('slideshowInterval');
    setState(() {
      _slideshowActive = true;
      _showUI = false;
    });
    _slideshowTimer = Timer.periodic(
      Duration(seconds: interval),
      (_) => _slideshowNext(),
    );
  }

  void _stopSlideshow() {
    _slideshowTimer?.cancel();
    _slideshowTimer = null;
    if (mounted) {
      setState(() => _slideshowActive = false);
    }
  }

  void _slideshowNext() {
    if (!mounted || _files.length <= 1) {
      _stopSlideshow();
      return;
    }

    final isRandom = SettingsService.getBool('slideshowRandomPlay');
    int nextIndex;
    if (isRandom) {
      do {
        nextIndex = _random.nextInt(_files.length);
      } while (nextIndex == _currentIndex && _files.length > 1);
    } else {
      nextIndex = (_currentIndex + 1) % _files.length;
    }

    final transition = SettingsService.getString('slideshowTransition');
    final duration = transition == 'Natural'
        ? const Duration(milliseconds: 400)
        : const Duration(milliseconds: 600);
    final curve = switch (transition) {
      'Fade' => Curves.easeInOut,
      'Slide' => Curves.easeInOutCubic,
      'Zoom' => Curves.easeOut,
      _ => Curves.easeInOut,
    };

    _pageController.animateToPage(nextIndex, duration: duration, curve: curve);
  }

  VaultFile get _currentFile => _files[_currentIndex];

  Future<Uint8List?> _decrypt(VaultFile file) {
    return _decryptFutures.putIfAbsent(file.id, () => _doDecrypt(file));
  }

  Future<Uint8List?> _doDecrypt(VaultFile file) async {
    if (_cache.containsKey(file.id)) return _cache[file.id];
    try {
      final f = File(file.vaultPath);
      if (!await f.exists()) {
        _cache[file.id] = null;
        return null;
      }
      final encrypted = await f.readAsBytes();
      final decrypted = await FileService.decryptFileAsync(encrypted);
      // Only cache image bytes; video bytes will be written to temp file
      // and should not be kept in memory
      if (file.isImage) {
        _cache[file.id] = decrypted;
      }
      return decrypted;
    } catch (_) {
      _cache[file.id] = null;
      return null;
    }
  }

  /// Remove cached bytes for a video after they've been written to temp file
  void _evictVideoCache(String fileId) {
    _cache.remove(fileId);
    _decryptFutures.remove(fileId);
  }

  void _toggleUI() {
    setState(() => _showUI = !_showUI);
  }

  // ── Actions ──────────────────────────────────────────────────────────

  Future<void> _share() async {
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l.sharingFile),
        behavior: SnackBarBehavior.floating,
      ),
    );

    try {
      final file = _currentFile;
      final decrypted = await _decrypt(file);
      if (decrypted == null || !mounted) return;

      final shareDir = await TempFileService.shareDir();
      final tempFile = File(
          '${shareDir.path}/${TempFileService.safeName(file.originalName)}');
      await tempFile.writeAsBytes(decrypted);

      await SharePlus.instance.share(
        ShareParams(files: [XFile(tempFile.path)]),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Share failed: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppTheme.error, size: 24),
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
                color: AppTheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l.delete,
              style: AppTheme.appFont(
                color: AppTheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    FileService.removeFile(_currentFile);

    if (_files.length <= 1) {
      if (mounted) Navigator.of(context).pop();
      return;
    }

    setState(() {
      _files.removeAt(_currentIndex);
      if (_currentIndex >= _files.length) {
        _currentIndex = _files.length - 1;
      }
    });
  }

  Future<void> _restore() async {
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
      if (_files.length <= 1) {
        Navigator.of(context).pop();
        return;
      }
      setState(() {
        _files.removeAt(_currentIndex);
        if (_currentIndex >= _files.length) {
          _currentIndex = _files.length - 1;
        }
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.failedToRestoreFile),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showInfo() {
    final file = _currentFile;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (ctx) =>
          _FileInfoSheet(file: file, decryptedBytes: _cache[file.id]),
    );
  }

  // ── Three-dot menu actions ────────────────────────────────────────────

  Future<void> _unhideFile() async {
    final result = await FileService.restoreFileToDevice(_currentFile);
    if (!mounted) return;
    final l = AppLocalizations.of(context);

    if (result != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.fileUnhiddenRestored),
          behavior: SnackBarBehavior.floating,
        ),
      );
      if (_files.length <= 1) {
        Navigator.of(context).pop();
        return;
      }
      setState(() {
        _files.removeAt(_currentIndex);
        if (_currentIndex >= _files.length) {
          _currentIndex = _files.length - 1;
        }
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.failedToRestoreFile),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _moveToFolder() async {
    final selectedFolder = await showDialog<String>(
      context: context,
      builder: (_) => const ChooseFolderDialog(),
    );

    if (selectedFolder == null || !mounted) return;

    if (selectedFolder == 'New Folder') {
      final name = await _showNewFolderDialog();
      if (name == null || !mounted) return;
      await FileService.createFolder(name);
      await FileService.moveFileToFolder(_currentFile, name);
    } else {
      await FileService.moveFileToFolder(_currentFile, selectedFolder);
    }

    if (!mounted) return;
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          l.movedToFolder(
            selectedFolder == 'New Folder' ? l.newFolder : selectedFolder,
          ),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );

    if (_files.length <= 1) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _files.removeAt(_currentIndex);
      if (_currentIndex >= _files.length) {
        _currentIndex = _files.length - 1;
      }
    });
  }

  Future<String?> _showNewFolderDialog() async {
    final controller = TextEditingController();
    final l = AppLocalizations.of(context);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          l.newFolder,
          style: AppTheme.appFont(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppTheme.onSurface,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: AppTheme.appFont(color: AppTheme.onSurface),
          decoration: InputDecoration(hintText: l.folderName),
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
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                FocusScope.of(ctx).unfocus();
                Navigator.pop(ctx, name);
              }
            },
            child: Text(
              l.create,
              style: AppTheme.appFont(color: AppTheme.primary),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openWith() async {
    // Open with external app - decrypt to temp and launch
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).openingExternalApp),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showThreeDotMenu() {
    final l = AppLocalizations.of(context);
    final isVideo = _currentFile.isVideo || _currentFile.isAudio;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Material(
        color: AppTheme.surfaceContainerHigh,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.onSurfaceVariant.withAlpha(60),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                // For videos, include the bottom-bar actions here since the
                // bottom bar is hidden to avoid overlapping video controls.
                if (isVideo) ...[
                  ListTile(
                    leading: Icon(Icons.share, color: AppTheme.primary),
                    title: Text(
                      l.share,
                      style: AppTheme.appFont(color: AppTheme.onSurface),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      _share();
                    },
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: Icon(Icons.delete_outline, color: AppTheme.error),
                    title: Text(
                      l.delete,
                      style: AppTheme.appFont(color: AppTheme.onSurface),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      _delete();
                    },
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: Icon(Icons.restore, color: AppTheme.primary),
                    title: Text(
                      l.restore,
                      style: AppTheme.appFont(color: AppTheme.onSurface),
                    ),
                    subtitle: Text(
                      l.restoreFileToDevice,
                      style: AppTheme.appFont(
                        color: AppTheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      _restore();
                    },
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: Icon(Icons.info_outline, color: AppTheme.primary),
                    title: Text(
                      l.info,
                      style: AppTheme.appFont(color: AppTheme.onSurface),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      _showInfo();
                    },
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                ],
                ListTile(
                  leading: Icon(Icons.visibility, color: AppTheme.primary),
                  title: Text(
                    l.unhide,
                    style: AppTheme.appFont(color: AppTheme.onSurface),
                  ),
                  subtitle: Text(
                    l.restoreFileToDevice,
                    style: AppTheme.appFont(
                      color: AppTheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _unhideFile();
                  },
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: Icon(Icons.drive_file_move, color: AppTheme.primary),
                  title: Text(
                    l.move,
                    style: AppTheme.appFont(color: AppTheme.onSurface),
                  ),
                  subtitle: Text(
                    l.moveToAnotherFolder,
                    style: AppTheme.appFont(
                      color: AppTheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _moveToFolder();
                  },
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: Icon(Icons.open_in_new, color: AppTheme.secondary),
                  title: Text(
                    l.openWith,
                    style: AppTheme.appFont(color: AppTheme.onSurface),
                  ),
                  subtitle: Text(
                    l.openUsingAnotherApp,
                    style: AppTheme.appFont(
                      color: AppTheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _openWith();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    if (_files.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Text(
            AppLocalizations.of(context).noFiles,
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: _toggleUI,
        child: Stack(
          children: [
            // Page view for swiping
            PageView.builder(
              controller: _pageController,
              itemCount: _files.length,
              onPageChanged: (index) {
                setState(() => _currentIndex = index);
                // If user manually swiped during slideshow, stop it
                if (_slideshowActive && !_slideshowTimer!.isActive) {
                  _stopSlideshow();
                }
              },
              itemBuilder: (context, index) {
                return _MediaPage(
                  file: _files[index],
                  decryptFuture: _decrypt(_files[index]),
                  isActive: index == _currentIndex,
                  showUI: _showUI,
                  onToggleUI: _toggleUI,
                  onVideoTempWritten: () => _evictVideoCache(_files[index].id),
                );
              },
            ),

            // Top bar
            if (_showUI)
              Positioned(top: 0, left: 0, right: 0, child: _buildTopBar()),

            // Bottom action bar (hidden for videos — they have their own controls)
            if (_showUI && !_currentFile.isVideo && !_currentFile.isAudio)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: _buildBottomBar(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black87, Colors.transparent],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(
            children: [
              // Back button
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
              // Index indicator
              const SizedBox(width: 4),
              Text(
                '${_currentIndex + 1} / ${_files.length}',
                style: AppTheme.appFont(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              // Slideshow toggle
              if (_files.length > 1)
                IconButton(
                  icon: Icon(
                    _slideshowActive ? Icons.stop : Icons.slideshow,
                    color: _slideshowActive ? AppTheme.error : Colors.white,
                  ),
                  tooltip: _slideshowActive ? 'Stop Slideshow' : 'Slideshow',
                  onPressed: _toggleSlideshow,
                ),
              // Hide UI toggle
              IconButton(
                icon: Icon(
                  _showUI ? Icons.visibility : Icons.visibility_off,
                  color: Colors.white,
                ),
                tooltip: 'Toggle UI',
                onPressed: _toggleUI,
              ),
              // Three-dot menu
              IconButton(
                icon: const Icon(Icons.more_vert, color: Colors.white),
                onPressed: _showThreeDotMenu,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Colors.black87, Colors.transparent],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          child: Builder(
            builder: (context) {
              final l = AppLocalizations.of(context);
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _BottomAction(
                    icon: Icons.share,
                    label: l.share,
                    onTap: _share,
                  ),
                  _BottomAction(
                    icon: Icons.delete_outline,
                    label: l.delete,
                    onTap: _delete,
                  ),
                  _BottomAction(
                    icon: Icons.restore,
                    label: l.restore,
                    onTap: _restore,
                  ),
                  _BottomAction(
                    icon: Icons.info_outline,
                    label: l.info,
                    onTap: _showInfo,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

// ── Bottom action button ──────────────────────────────────────────────────────

class _BottomAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _BottomAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              style: AppTheme.appFont(
                color: Colors.white70,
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

// ── Single media page (inside PageView) ───────────────────────────────────────

class _MediaPage extends StatefulWidget {
  final VaultFile file;
  final Future<Uint8List?> decryptFuture;
  final bool isActive;
  final bool showUI;
  final VoidCallback? onToggleUI;
  final VoidCallback? onVideoTempWritten;

  const _MediaPage({
    required this.file,
    required this.decryptFuture,
    this.isActive = false,
    this.showUI = true,
    this.onToggleUI,
    this.onVideoTempWritten,
  });

  @override
  State<_MediaPage> createState() => _MediaPageState();
}

class _MediaPageState extends State<_MediaPage> {
  VideoPlayerController? _videoController;
  bool _videoReady = false;
  bool _videoError = false;

  // Video controls state
  bool _showControls = true;
  Timer? _hideControlsTimer;
  bool _isSeeking = false;
  double _seekPosition = 0;
  double _playbackSpeed = 1.0;
  double _volume = 1.0;
  bool _isFullscreen = false;
  bool _showVolumeSlider = false;
  bool _showSpeedMenu = false;

  static const _speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

  @override
  void initState() {
    super.initState();
    if (widget.file.isVideo || widget.file.isAudio) {
      _initVideo();
    }
  }

  @override
  void didUpdateWidget(_MediaPage old) {
    super.didUpdateWidget(old);
    if ((widget.file.isVideo || widget.file.isAudio) &&
        _videoController != null) {
      if (widget.isActive && !_videoController!.value.isPlaying) {
        if (SettingsService.getBool('playVideoMode') && _videoReady) {
          _videoController!.play();
          _scheduleHideControls();
        }
      } else if (!widget.isActive && _videoController!.value.isPlaying) {
        _videoController!.pause();
      }
    }
  }

  Future<void> _initVideo() async {
    try {
      final tempDir = await TempFileService.plainDir();
      final nameParts = widget.file.originalName.split('.');
      final ext = nameParts.length > 1 ? nameParts.last : 'mp4';
      final tempFile = File(
        '${tempDir.path}/vault_video_${widget.file.id}.$ext',
      );
      if (!await tempFile.exists()) {
        final bytes = await widget.decryptFuture;
        if (bytes == null || !mounted) return;
        await tempFile.writeAsBytes(bytes);
      }

      widget.onVideoTempWritten?.call();

      final controller = VideoPlayerController.file(tempFile);
      await controller.initialize();
      if (!mounted) {
        controller.dispose();
        return;
      }

      controller.setLooping(true);
      controller.addListener(_onVideoUpdate);
      setState(() {
        _videoController = controller;
        _videoReady = true;
      });

      if (widget.isActive && SettingsService.getBool('playVideoMode')) {
        controller.play();
        _scheduleHideControls();
      }
    } catch (_) {
      if (mounted) setState(() => _videoError = true);
    }
  }

  bool _wakelockEnabled = false;

  void _onVideoUpdate() {
    if (!mounted) return;
    // Keep screen awake while video is playing
    final playing = _videoController?.value.isPlaying ?? false;
    if (playing && !_wakelockEnabled) {
      _wakelockEnabled = true;
      WakelockPlus.enable();
    } else if (!playing && _wakelockEnabled) {
      _wakelockEnabled = false;
      WakelockPlus.disable();
    }
    if (!_isSeeking) setState(() {});
  }

  void _scheduleHideControls() {
    _hideControlsTimer?.cancel();
    _hideControlsTimer = Timer(const Duration(seconds: 3), () {
      if (mounted &&
          _videoController != null &&
          _videoController!.value.isPlaying) {
        setState(() {
          _showControls = false;
          _showVolumeSlider = false;
          _showSpeedMenu = false;
        });
      }
    });
  }

  void _toggleControls() {
    setState(() {
      _showControls = !_showControls;
      if (!_showControls) {
        _showVolumeSlider = false;
        _showSpeedMenu = false;
      }
    });
    if (_showControls) {
      _scheduleHideControls();
    }
    // Also toggle the parent UI (top bar / bottom bar)
    widget.onToggleUI?.call();
  }

  void _togglePlayPause() {
    if (_videoController == null) return;
    setState(() {
      if (_videoController!.value.isPlaying) {
        _videoController!.pause();
        _hideControlsTimer?.cancel();
        _showControls = true;
      } else {
        _videoController!.play();
        _scheduleHideControls();
      }
    });
  }

  void _skipForward() {
    if (_videoController == null) return;
    final current = _videoController!.value.position;
    final duration = _videoController!.value.duration;
    final target = current + const Duration(seconds: 10);
    _videoController!.seekTo(target > duration ? duration : target);
    _scheduleHideControls();
  }

  void _skipBackward() {
    if (_videoController == null) return;
    final current = _videoController!.value.position;
    final target = current - const Duration(seconds: 10);
    _videoController!.seekTo(target < Duration.zero ? Duration.zero : target);
    _scheduleHideControls();
  }

  void _setSpeed(double speed) {
    _playbackSpeed = speed;
    _videoController?.setPlaybackSpeed(speed);
    setState(() => _showSpeedMenu = false);
    _scheduleHideControls();
  }

  void _setVolume(double vol) {
    _volume = vol;
    _videoController?.setVolume(vol);
    setState(() {});
    _scheduleHideControls();
  }

  void _toggleFullscreen() {
    setState(() => _isFullscreen = !_isFullscreen);
    if (_isFullscreen) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    _scheduleHideControls();
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (h > 0) return '$h:$m:$s';
    return '$m:$s';
  }

  @override
  void dispose() {
    _hideControlsTimer?.cancel();
    _videoController?.removeListener(_onVideoUpdate);
    _videoController?.dispose();
    // Release wakelock when leaving
    if (_wakelockEnabled) {
      WakelockPlus.disable();
    }
    // Restore orientation and system UI on dispose
    if (_isFullscreen) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.file.isImage) {
      return FutureBuilder<Uint8List?>(
        future: widget.decryptFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(color: AppTheme.primary),
            );
          }
          if (snapshot.hasData && snapshot.data != null) {
            return Hero(
              tag: 'vault_file_${widget.file.id}',
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 5.0,
                child: Center(
                  child: Image.memory(
                    snapshot.data!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _buildPlaceholder(),
                  ),
                ),
              ),
            );
          }
          return _buildPlaceholder();
        },
      );
    }

    if (widget.file.isVideo) {
      if (_videoReady && _videoController != null) {
        return _buildVideoPlayer();
      }
      if (_videoError) return _buildPlaceholder();
      return Center(child: CircularProgressIndicator(color: AppTheme.primary));
    }

    if (widget.file.isAudio) {
      if (_videoReady && _videoController != null) {
        return _buildAudioPlayer();
      }
      if (_videoError) return _buildPlaceholder();
      return Center(child: CircularProgressIndicator(color: AppTheme.primary));
    }

    return _buildPlaceholder();
  }

  Widget _buildVideoPlayer() {
    final vc = _videoController!;
    final value = vc.value;
    final position = _isSeeking
        ? Duration(milliseconds: _seekPosition.toInt())
        : value.position;
    final duration = value.duration;
    final progress = duration.inMilliseconds > 0
        ? position.inMilliseconds / duration.inMilliseconds
        : 0.0;

    return GestureDetector(
      onTap: _toggleControls,
      // Double tap left/right to skip
      onDoubleTapDown: (details) {
        final width = MediaQuery.of(context).size.width;
        if (details.globalPosition.dx < width / 3) {
          _skipBackward();
        } else if (details.globalPosition.dx > width * 2 / 3) {
          _skipForward();
        } else {
          _togglePlayPause();
        }
      },
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Video
          Center(
            child: AspectRatio(
              aspectRatio: value.aspectRatio,
              child: VideoPlayer(vc),
            ),
          ),

          // Controls overlay
          if (_showControls || !value.isPlaying) ...[
            // Semi-transparent background
            Positioned.fill(child: Container(color: Colors.black38)),

            // Center play/pause + skip buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Skip backward
                _ControlButton(
                  icon: Icons.replay_10,
                  size: 32,
                  onTap: _skipBackward,
                ),
                const SizedBox(width: 32),
                // Play / Pause
                _ControlButton(
                  icon: value.isPlaying ? Icons.pause : Icons.play_arrow,
                  size: 48,
                  bgSize: 64,
                  hasBg: true,
                  onTap: _togglePlayPause,
                ),
                const SizedBox(width: 32),
                // Skip forward
                _ControlButton(
                  icon: Icons.forward_10,
                  size: 32,
                  onTap: _skipForward,
                ),
              ],
            ),

            // Bottom controls: seek bar, time, speed, volume, fullscreen
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Colors.black87, Colors.transparent],
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Seek bar
                      SliderTheme(
                        data: SliderThemeData(
                          trackHeight: 3,
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 6,
                          ),
                          overlayShape: const RoundSliderOverlayShape(
                            overlayRadius: 14,
                          ),
                          activeTrackColor: AppTheme.primary,
                          inactiveTrackColor: Colors.white24,
                          thumbColor: AppTheme.primary,
                          overlayColor: AppTheme.primary.withAlpha(40),
                        ),
                        child: Slider(
                          value: progress.clamp(0.0, 1.0),
                          onChangeStart: (v) {
                            _isSeeking = true;
                            _hideControlsTimer?.cancel();
                          },
                          onChanged: (v) {
                            setState(() {
                              _seekPosition = v * duration.inMilliseconds;
                            });
                          },
                          onChangeEnd: (v) {
                            _isSeeking = false;
                            vc.seekTo(
                              Duration(
                                milliseconds: (v * duration.inMilliseconds)
                                    .toInt(),
                              ),
                            );
                            _scheduleHideControls();
                          },
                        ),
                      ),

                      // Time + action buttons row
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Row(
                          children: [
                            // Current / Duration
                            Text(
                              '${_formatDuration(position)} / ${_formatDuration(duration)}',
                              style: AppTheme.appFont(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                            const Spacer(),

                            // Speed button
                            _buildSpeedButton(),

                            const SizedBox(width: 4),

                            // Volume button
                            _buildVolumeButton(),

                            const SizedBox(width: 4),

                            // Fullscreen button
                            InkWell(
                              onTap: _toggleFullscreen,
                              borderRadius: BorderRadius.circular(20),
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: Icon(
                                  _isFullscreen
                                      ? Icons.fullscreen_exit
                                      : Icons.fullscreen,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Volume slider popup
            if (_showVolumeSlider)
              Positioned(right: 52, bottom: 90, child: _buildVolumePopup()),

            // Speed menu popup
            if (_showSpeedMenu)
              Positioned(right: 80, bottom: 90, child: _buildSpeedPopup()),
          ],
        ],
      ),
    );
  }

  Widget _buildAudioPlayer() {
    final vc = _videoController!;
    final value = vc.value;
    final position = _isSeeking
        ? Duration(milliseconds: _seekPosition.toInt())
        : value.position;
    final duration = value.duration;
    final progress = duration.inMilliseconds > 0
        ? position.inMilliseconds / duration.inMilliseconds
        : 0.0;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Album art placeholder
            Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                color: AppTheme.primary.withAlpha(25),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.music_note_rounded,
                size: 72,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 24),

            // File name
            Text(
              widget.file.originalName,
              style: AppTheme.appFont(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              widget.file.sizeLabel,
              style: AppTheme.appFont(color: Colors.white38, fontSize: 12),
            ),
            const SizedBox(height: 28),

            // Seek bar
            SliderTheme(
              data: SliderThemeData(
                trackHeight: 3,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                activeTrackColor: AppTheme.primary,
                inactiveTrackColor: Colors.white24,
                thumbColor: AppTheme.primary,
                overlayColor: AppTheme.primary.withAlpha(40),
              ),
              child: Slider(
                value: progress.clamp(0.0, 1.0),
                onChangeStart: (_) {
                  _isSeeking = true;
                  _hideControlsTimer?.cancel();
                },
                onChanged: (v) {
                  setState(() {
                    _seekPosition = v * duration.inMilliseconds;
                  });
                },
                onChangeEnd: (v) {
                  _isSeeking = false;
                  vc.seekTo(
                    Duration(
                      milliseconds: (v * duration.inMilliseconds).toInt(),
                    ),
                  );
                },
              ),
            ),

            // Time labels
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatDuration(position),
                    style: AppTheme.appFont(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    _formatDuration(duration),
                    style: AppTheme.appFont(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Playback controls
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Speed
                _buildSpeedButton(),
                const SizedBox(width: 16),
                // Skip backward
                _ControlButton(
                  icon: Icons.replay_10,
                  size: 28,
                  onTap: _skipBackward,
                ),
                const SizedBox(width: 20),
                // Play / Pause
                _ControlButton(
                  icon: value.isPlaying ? Icons.pause : Icons.play_arrow,
                  size: 40,
                  bgSize: 56,
                  hasBg: true,
                  onTap: _togglePlayPause,
                ),
                const SizedBox(width: 20),
                // Skip forward
                _ControlButton(
                  icon: Icons.forward_10,
                  size: 28,
                  onTap: _skipForward,
                ),
                const SizedBox(width: 16),
                // Volume
                _buildVolumeButton(),
              ],
            ),

            // Speed popup (shown above controls)
            if (_showSpeedMenu)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: _buildSpeedPopup(),
              ),

            // Volume popup
            if (_showVolumeSlider)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: SizedBox(
                  width: 200,
                  child: SliderTheme(
                    data: SliderThemeData(
                      trackHeight: 3,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 6,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 12,
                      ),
                      activeTrackColor: AppTheme.primary,
                      inactiveTrackColor: Colors.white24,
                      thumbColor: AppTheme.primary,
                      overlayColor: AppTheme.primary.withAlpha(40),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.volume_down,
                          color: Colors.white54,
                          size: 18,
                        ),
                        Expanded(
                          child: Slider(
                            value: _volume,
                            min: 0.0,
                            max: 1.0,
                            onChanged: _setVolume,
                          ),
                        ),
                        Icon(Icons.volume_up, color: Colors.white54, size: 18),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpeedButton() {
    return InkWell(
      onTap: () {
        setState(() {
          _showSpeedMenu = !_showSpeedMenu;
          _showVolumeSlider = false;
        });
        _hideControlsTimer?.cancel();
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: _showSpeedMenu ? Colors.white24 : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          '${_playbackSpeed}x',
          style: AppTheme.appFont(
            color: _playbackSpeed != 1.0 ? AppTheme.primary : Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildSpeedPopup() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerHigh.withAlpha(230),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: _speeds.map((speed) {
          final isActive = _playbackSpeed == speed;
          return InkWell(
            onTap: () => _setSpeed(speed),
            child: Container(
              width: 72,
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                '${speed}x',
                textAlign: TextAlign.center,
                style: AppTheme.appFont(
                  color: isActive ? AppTheme.primary : Colors.white,
                  fontSize: 13,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildVolumeButton() {
    return InkWell(
      onTap: () {
        setState(() {
          _showVolumeSlider = !_showVolumeSlider;
          _showSpeedMenu = false;
        });
        _hideControlsTimer?.cancel();
      },
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(
          _volume == 0
              ? Icons.volume_off
              : _volume < 0.5
              ? Icons.volume_down
              : Icons.volume_up,
          color: _showVolumeSlider ? AppTheme.primary : Colors.white,
          size: 22,
        ),
      ),
    );
  }

  Widget _buildVolumePopup() {
    return Container(
      height: 140,
      width: 40,
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerHigh.withAlpha(230),
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: RotatedBox(
        quarterTurns: 3,
        child: SliderTheme(
          data: SliderThemeData(
            trackHeight: 3,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
            activeTrackColor: AppTheme.primary,
            inactiveTrackColor: Colors.white24,
            thumbColor: AppTheme.primary,
            overlayColor: AppTheme.primary.withAlpha(40),
          ),
          child: Slider(
            value: _volume,
            min: 0.0,
            max: 1.0,
            onChanged: _setVolume,
          ),
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(15),
              shape: BoxShape.circle,
            ),
            child: Icon(widget.file.icon, size: 40, color: Colors.white54),
          ),
          const SizedBox(height: 16),
          Text(
            widget.file.originalName,
            style: AppTheme.appFont(color: Colors.white70, fontSize: 14),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            widget.file.sizeLabel,
            style: AppTheme.appFont(color: Colors.white38, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

// ── Control button for video overlay ─────────────────────────────────────────

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final double size;
  final double? bgSize;
  final bool hasBg;
  final VoidCallback onTap;

  const _ControlButton({
    required this.icon,
    required this.size,
    this.bgSize,
    this.hasBg = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: bgSize ?? size + 16,
        height: bgSize ?? size + 16,
        decoration: hasBg
            ? const BoxDecoration(color: Colors.black54, shape: BoxShape.circle)
            : null,
        alignment: Alignment.center,
        child: Icon(icon, color: Colors.white, size: size),
      ),
    );
  }
}

// ── File Info Sheet ───────────────────────────────────────────────────────────

class _FileInfoSheet extends StatelessWidget {
  final VaultFile file;
  final Uint8List? decryptedBytes;

  const _FileInfoSheet({required this.file, this.decryptedBytes});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final modeLabel = file.mode == 'encryption' ? l.encrypt : l.hide;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: AppTheme.onSurfaceVariant.withAlpha(60),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Title
            Text(
              l.fileInformation,
              style: AppTheme.appFont(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppTheme.onSurface,
              ),
            ),
            const SizedBox(height: 20),
            // Properties
            _InfoRow(label: l.fileName, value: file.originalName),
            _InfoRow(label: l.fileSize, value: file.sizeLabel),
            if (file.isImage && decryptedBytes != null)
              _ImageDimensionRow(bytes: decryptedBytes!),
            _InfoRow(label: l.addedTime, value: _formatDateTime(file.addedAt)),
            _InfoRow(
              label: l.createdTime,
              value: _formatDateTime(file.addedAt),
            ),
            _InfoRow(label: l.filePath, value: file.vaultPath),
            _InfoRow(
              label: l.originalPath,
              value: file.originalPath.isNotEmpty
                  ? file.originalPath
                  : 'Unknown',
            ),
            _InfoRow(label: l.encryptionMode, value: modeLabel),
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final month = months[dt.month - 1];
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final amPm = dt.hour < 12 ? 'AM' : 'PM';
    final min = dt.minute.toString().padLeft(2, '0');
    return '$month ${dt.day}, ${dt.year} $hour:$min $amPm';
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: AppTheme.appFont(
                fontSize: 13,
                color: AppTheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTheme.appFont(fontSize: 13, color: AppTheme.onSurface),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Decodes image to get dimensions asynchronously.
class _ImageDimensionRow extends StatefulWidget {
  final Uint8List bytes;

  const _ImageDimensionRow({required this.bytes});

  @override
  State<_ImageDimensionRow> createState() => _ImageDimensionRowState();
}

class _ImageDimensionRowState extends State<_ImageDimensionRow> {
  String _dimensions = 'Loading...';

  @override
  void initState() {
    super.initState();
    _loadDimensions();
  }

  Future<void> _loadDimensions() async {
    try {
      final image = await decodeImageFromList(widget.bytes);
      if (mounted) {
        setState(() {
          _dimensions = '${image.width} x ${image.height}';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _dimensions = 'Unknown');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return _InfoRow(label: l.imageSize, value: _dimensions);
  }
}
