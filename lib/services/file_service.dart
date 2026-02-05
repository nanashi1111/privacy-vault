import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../theme/app_theme.dart';
import 'atomic_file.dart';
import 'crypto_service.dart';
import 'media_service.dart';
import 'settings_service.dart';
import 'vault_path_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Data Models
// ─────────────────────────────────────────────────────────────────────────────

/// Represents a file stored in the vault.
class VaultFile {
  final String id;
  final String originalName;
  final String originalPath;
  final String vaultPath;
  final String mode; // 'encryption' or 'hidden'
  final String folder; // 'Pictures', 'Videos', 'Files'
  final int sizeBytes;
  final DateTime addedAt;
  final bool isDeleted;
  final DateTime? deletedAt;

  const VaultFile({
    required this.id,
    required this.originalName,
    required this.originalPath,
    required this.vaultPath,
    required this.mode,
    required this.folder,
    required this.sizeBytes,
    required this.addedAt,
    this.isDeleted = false,
    this.deletedAt,
  });

  VaultFile copyWith({
    String? id,
    String? originalName,
    String? originalPath,
    String? vaultPath,
    String? mode,
    String? folder,
    int? sizeBytes,
    DateTime? addedAt,
    bool? isDeleted,
    DateTime? Function()? deletedAt,
  }) {
    return VaultFile(
      id: id ?? this.id,
      originalName: originalName ?? this.originalName,
      originalPath: originalPath ?? this.originalPath,
      vaultPath: vaultPath ?? this.vaultPath,
      mode: mode ?? this.mode,
      folder: folder ?? this.folder,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      addedAt: addedAt ?? this.addedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: deletedAt != null ? deletedAt() : this.deletedAt,
    );
  }

  String get sizeLabel {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    if (sizeBytes < 1024 * 1024 * 1024) {
      return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(sizeBytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  IconData get icon {
    final ext = originalName.split('.').last.toLowerCase();
    if (['jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp', 'svg'].contains(ext)) {
      return Icons.image;
    }
    if (['mp4', 'mov', 'avi', 'mkv', 'webm', 'flv', '3gp'].contains(ext)) {
      return Icons.videocam;
    }
    if (['mp3', 'wav', 'aac', 'flac', 'ogg', 'm4a', 'wma'].contains(ext)) {
      return Icons.music_note;
    }
    if (['pdf'].contains(ext)) return Icons.picture_as_pdf;
    if (['doc', 'docx', 'txt', 'rtf', 'odt'].contains(ext)) {
      return Icons.description;
    }
    if (['zip', 'rar', '7z', 'tar', 'gz'].contains(ext)) {
      return Icons.archive;
    }
    if (['apk', 'exe', 'dmg', 'msi'].contains(ext)) {
      return Icons.apps;
    }
    // Fallback: use vault folder hint for files without recognized extension
    if (folder == 'Videos') return Icons.videocam;
    if (folder == 'Pictures') return Icons.image;
    return Icons.insert_drive_file;
  }

  String get fileCategory {
    final ext = originalName.split('.').last.toLowerCase();
    if (['jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp', 'svg'].contains(ext)) {
      return 'image';
    }
    if (['mp4', 'mov', 'avi', 'mkv', 'webm', 'flv', '3gp'].contains(ext)) {
      return 'video';
    }
    if (['mp3', 'wav', 'aac', 'flac', 'ogg', 'm4a', 'wma'].contains(ext)) {
      return 'audio';
    }
    if (['txt', 'rtf', 'md', 'log', 'csv', 'json', 'xml'].contains(ext)) {
      return 'text';
    }
    // Fallback: use the vault folder as a hint — files without a recognized
    // extension (e.g. screen recordings stored as just the app name) can
    // still be categorised by the folder they were imported into.
    if (folder == 'Videos') return 'video';
    if (folder == 'Pictures') return 'image';
    return 'other';
  }

  bool get isImage => fileCategory == 'image';
  bool get isVideo => fileCategory == 'video';
  bool get isAudio => fileCategory == 'audio';
  bool get isText => fileCategory == 'text';

  Map<String, dynamic> toJson() => {
        'id': id,
        'originalName': originalName,
        'originalPath': originalPath,
        'vaultPath': vaultPath,
        'mode': mode,
        'folder': folder,
        'sizeBytes': sizeBytes,
        'addedAt': addedAt.toIso8601String(),
        'isDeleted': isDeleted,
        'deletedAt': deletedAt?.toIso8601String(),
      };

  factory VaultFile.fromJson(Map<String, dynamic> json) => VaultFile(
        id: json['id'] as String,
        originalName: json['originalName'] as String,
        originalPath: json['originalPath'] as String? ?? '',
        vaultPath: json['vaultPath'] as String,
        mode: json['mode'] as String,
        folder: json['folder'] as String,
        sizeBytes: json['sizeBytes'] as int,
        addedAt: DateTime.parse(json['addedAt'] as String),
        isDeleted: json['isDeleted'] as bool? ?? false,
        deletedAt: json['deletedAt'] != null
            ? DateTime.parse(json['deletedAt'] as String)
            : null,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is VaultFile && other.id == id);

  @override
  int get hashCode => id.hashCode;
}

/// Represents a note stored in the vault.
class VaultNote {
  final String id;
  final String title;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;
  final DateTime? deletedAt;

  const VaultNote({
    required this.id,
    required this.title,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
    this.deletedAt,
  });

  VaultNote copyWith({
    String? id,
    String? title,
    String? content,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDeleted,
    DateTime? Function()? deletedAt,
  }) {
    return VaultNote(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: deletedAt != null ? deletedAt() : this.deletedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'isDeleted': isDeleted,
        'deletedAt': deletedAt?.toIso8601String(),
      };

  factory VaultNote.fromJson(Map<String, dynamic> json) => VaultNote(
        id: json['id'] as String,
        title: json['title'] as String,
        content: json['content'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
        isDeleted: json['isDeleted'] as bool? ?? false,
        deletedAt: json['deletedAt'] != null
            ? DateTime.parse(json['deletedAt'] as String)
            : null,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is VaultNote && other.id == id);

  @override
  int get hashCode => id.hashCode;
}

// ─────────────────────────────────────────────────────────────────────────────
// File Service — core data layer for ALL vault operations
// ─────────────────────────────────────────────────────────────────────────────

/// Manages file picking, encryption/hiding, vault storage, recycle bin,
/// note management, and JSON persistence.
class FileService {
  FileService._();

  // ── In-memory state ────────────────────────────────────────────────────
  static List<VaultFile> _files = [];
  static List<VaultNote> _notes = [];
  static List<String> _customFolders = [];
  static bool _initialized = false;

  /// Notifier that increments whenever vault data changes.
  /// Screens can listen to this to auto-refresh their UI.
  static final dataVersion = ValueNotifier<int>(0);

  static void _notifyChange() {
    dataVersion.value++;
  }

  /// Default folders that cannot be deleted.
  static const List<String> defaultFolders = ['Pictures', 'Videos', 'Files'];

  /// Get all folder names (defaults + custom).
  static List<String> getAllFolders() {
    return [...defaultFolders, ..._customFolders];
  }

  /// Get only custom folders.
  static List<String> getCustomFolders() => List.unmodifiable(_customFolders);

  /// Create a new custom folder. Returns true if created, false if it already exists.
  static Future<bool> createFolder(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return false;
    if (defaultFolders.contains(trimmed) || _customFolders.contains(trimmed)) {
      return false;
    }
    _customFolders.add(trimmed);
    await _save();
    return true;
  }

  /// Create a subfolder under [parentFolder].
  /// The subfolder is stored as "parentFolder/name" in _customFolders.
  /// Returns true if created, false if it already exists or name is invalid.
  static Future<bool> createSubfolder(String parentFolder, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.contains('/')) return false;
    final fullPath = '$parentFolder/$trimmed';
    if (_customFolders.contains(fullPath)) return false;
    _customFolders.add(fullPath);
    await _save();
    return true;
  }

  /// Get direct subfolders of [parentFolder].
  /// Returns the full path strings (e.g. "Pictures/Vacation").
  static List<String> getSubfolders(String parentFolder) {
    final prefix = '$parentFolder/';
    return _customFolders.where((f) {
      if (!f.startsWith(prefix)) return false;
      // Only direct children — no further '/' after the prefix
      return !f.substring(prefix.length).contains('/');
    }).toList();
  }

  /// Get the display name (last segment) of a folder path.
  static String getFolderDisplayName(String folderPath) {
    final idx = folderPath.lastIndexOf('/');
    return idx == -1 ? folderPath : folderPath.substring(idx + 1);
  }

  /// Delete a custom folder and move its files to recycle bin.
  /// Also deletes all subfolders recursively.
  /// Returns the number of files moved to recycle bin.
  /// Cannot delete default folders.
  static Future<int> deleteFolder(String name) async {
    if (defaultFolders.contains(name)) return -1;
    if (!_customFolders.contains(name)) return -1;

    // Collect this folder and all its subfolders
    final prefix = '$name/';
    final foldersToDelete = _customFolders
        .where((f) => f == name || f.startsWith(prefix))
        .toSet();

    // Move all files in these folders to recycle bin
    int count = 0;
    for (int i = 0; i < _files.length; i++) {
      if (foldersToDelete.contains(_files[i].folder) && !_files[i].isDeleted) {
        _files[i] = _files[i].copyWith(
          isDeleted: true,
          deletedAt: () => DateTime.now(),
        );
        count++;
      }
    }

    _customFolders.removeWhere((f) => foldersToDelete.contains(f));
    await _save();
    return count;
  }

  /// Delete a subfolder and move its files to recycle bin.
  /// Also deletes all nested subfolders recursively.
  /// Returns the number of files moved to recycle bin.
  static Future<int> deleteSubfolder(String folderPath) async {
    if (!_customFolders.contains(folderPath)) return -1;

    final prefix = '$folderPath/';
    final foldersToDelete = _customFolders
        .where((f) => f == folderPath || f.startsWith(prefix))
        .toSet();

    int count = 0;
    for (int i = 0; i < _files.length; i++) {
      if (foldersToDelete.contains(_files[i].folder) && !_files[i].isDeleted) {
        _files[i] = _files[i].copyWith(
          isDeleted: true,
          deletedAt: () => DateTime.now(),
        );
        count++;
      }
    }

    _customFolders.removeWhere((f) => foldersToDelete.contains(f));
    await _save();
    return count;
  }

  // ── UUID generator (no external package) ───────────────────────────────

  static String _generateId() {
    return '${DateTime.now().millisecondsSinceEpoch}${Random().nextInt(99999)}';
  }

  // ═══════════════════════════════════════════════════════════════════════
  // Initialization & Persistence
  // ═══════════════════════════════════════════════════════════════════════

  /// Initialize the service — load persisted state from JSON.
  /// Call this once at app start (e.g. in main or first screen).
  static Future<void> init({bool force = false}) async {
    if (_initialized && !force) return;
    await _load();
    _initialized = true;
  }

  /// Path to the JSON persistence file.
  static Future<String> _dbPath() async {
    final dir = await VaultPathService.getVaultDir();
    return '${dir.path}/vault_db.json';
  }

  /// True when vault_db.json exists but neither it nor its backup could be
  /// read/parsed. While set, [_save] refuses to write so the real index is
  /// never replaced by the empty in-memory state, and imports are refused
  /// (see [ensureIndexWritable]). Cleared by a successful [init] (force).
  static bool _loadFailed = false;
  static bool get loadFailed => _loadFailed;

  /// Throws [PersistedDataUnreadableException] if the index could not be
  /// loaded. Call before any operation that moves data into the vault (and
  /// e.g. deletes the source), since its index entry could not be persisted.
  static Future<void> ensureIndexWritable() async {
    if (_loadFailed) {
      throw PersistedDataUnreadableException(await _dbPath());
    }
  }

  /// Load vault state from JSON file on disk (with .bak fallback).
  static Future<void> _load() async {
    try {
      final path = await _dbPath();
      final data = await AtomicFile.read<Map<String, dynamic>>(
        path,
        (jsonStr) => Map<String, dynamic>.from(jsonDecode(jsonStr) as Map),
      );
      if (data == null) {
        _files = [];
        _notes = [];
        _customFolders = [];
        _loadFailed = false;
        return;
      }

      final filesJson = data['files'] as List<dynamic>? ?? [];
      final files = filesJson
          .map((e) => VaultFile.fromJson(e as Map<String, dynamic>))
          .toList();

      final notesJson = data['notes'] as List<dynamic>? ?? [];
      final notes = notesJson
          .map((e) => VaultNote.fromJson(e as Map<String, dynamic>))
          .toList();

      final foldersJson = data['customFolders'] as List<dynamic>? ?? [];
      _files = files;
      _notes = notes;
      _customFolders = foldersJson.cast<String>().toList();
      _loadFailed = false;
    } catch (e) {
      debugPrint('FileService._load error: $e');
      _files = [];
      _notes = [];
      _customFolders = [];
      _loadFailed = true;
    }
  }

  /// Persist the current in-memory state to JSON (atomic tmp + rename).
  static Future<void> _save() async {
    _notifyChange();
    if (_loadFailed) {
      debugPrint('FileService._save skipped: vault_db.json failed to load');
      return;
    }
    try {
      final path = await _dbPath();
      final data = {
        'files': _files.map((f) => f.toJson()).toList(),
        'notes': _notes.map((n) => n.toJson()).toList(),
        'customFolders': _customFolders,
      };
      // Encode synchronously so the snapshot reflects state at call time.
      final jsonStr = const JsonEncoder.withIndent('  ').convert(data);
      await AtomicFile.writeString(path, jsonStr);
    } catch (e) {
      debugPrint('FileService._save error: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  // File Queries
  // ═══════════════════════════════════════════════════════════════════════

  /// Get active (non-deleted) files in a vault folder.
  static List<VaultFile> getFilesInFolder(String folder) {
    return _files
        .where((f) => f.folder == folder && !f.isDeleted)
        .toList();
  }

  /// Get all active (non-deleted) files across all folders.
  static List<VaultFile> getAllFiles() {
    return _files.where((f) => !f.isDeleted).toList();
  }

  /// Get active file count for a specific folder.
  static int getFolderCount(String folder) {
    return _files.where((f) => f.folder == folder && !f.isDeleted).length;
  }

  /// Get total active file count across all folders.
  static int getTotalCount() {
    return _files.where((f) => !f.isDeleted).length;
  }

  // ═══════════════════════════════════════════════════════════════════════
  // File Picking (no permission re-request — already granted at startup)
  // ═══════════════════════════════════════════════════════════════════════

  static Future<List<PlatformFile>> pickFiles(
    BuildContext context, {
    FileType type = FileType.any,
    List<String>? allowedExtensions,
  }) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: type,
        allowMultiple: true,
        allowedExtensions: allowedExtensions,
      );
      if (result == null || result.files.isEmpty) return [];
      return result.files.where((f) => f.path != null).toList();
    } catch (e) {
      debugPrint('FileService.pickFiles error: $e');
      return [];
    }
  }

  static Future<List<PlatformFile>> pickImages(BuildContext context) =>
      pickFiles(context, type: FileType.image);

  static Future<List<PlatformFile>> pickVideos(BuildContext context) =>
      pickFiles(context, type: FileType.video);

  static Future<List<PlatformFile>> pickDocuments(BuildContext context) =>
      pickFiles(context, type: FileType.custom, allowedExtensions: [
        'pdf', 'doc', 'docx', 'xls', 'xlsx', 'txt', 'zip', 'rar',
      ]);

  static Future<List<PlatformFile>> pickAnyFiles(BuildContext context) =>
      pickFiles(context, type: FileType.any);

  // ═══════════════════════════════════════════════════════════════════════
  // File Processing (encrypt + store + persist)
  // ═══════════════════════════════════════════════════════════════════════

  /// Process picked files: encrypt and move into vault.
  ///
  /// **Both modes encrypt the file data** so it's unreadable even if someone
  /// finds the vault directory with a file manager + "show hidden files".
  ///
  /// Difference between modes:
  /// - **Encrypt**: scrambled filename (e.g. `1719384_2847.enc`) — impossible
  ///   to guess what the file is even by looking at the filename.
  /// - **Hidden**: encrypted data but the vault filename contains the original
  ///   name hash for easier internal management. Still `.enc` extension so it
  ///   can't be opened by any other app.
  ///
  /// **Important:** file_picker returns CACHE copies of picked files, not the
  /// originals. The encrypted copy in the vault is made from this cache copy.
  /// The original file remains in the gallery/file system — the user should
  /// manually delete it from their gallery for full security. A snackbar is
  /// shown to remind them.
  static Future<List<VaultFile>> processFiles({
    required List<PlatformFile> files,
    required String folder,
    required String mode, // 'encryption' or 'hidden'
  }) async {
    await ensureIndexWritable();
    final vaultDir = await _getVaultDirectory(folder);
    final results = <VaultFile>[];

    for (final file in files) {
      if (file.path == null) continue;
      final sourceFile = File(file.path!);
      if (!await sourceFile.exists()) continue;

      final id = _generateId();
      final destName = _generateVaultFileName(file.name, mode);
      final destPath = '${vaultDir.path}/$destName';

      // BOTH modes encrypt the data with AES-256 — the file is always unreadable
      // Streaming file-to-file encrypt keeps memory bounded for large videos.
      await CryptoService.encryptFileToFileAsync(
        inputPath: file.path!,
        outputPath: destPath,
      );

      // Try to delete the cache copy provided by file_picker.
      // NOTE: This deletes the CACHE copy, NOT the original from gallery.
      // file_picker copies files to a temp/cache path. The original remains
      // in the user's gallery/storage. There is no reliable cross-platform
      // way to delete the original via file_picker alone.
      try {
        await sourceFile.delete();
      } catch (_) {
        // May fail if file is read-only or on external storage
      }

      final vaultFile = VaultFile(
        id: id,
        originalName: file.name,
        originalPath: file.path!,
        vaultPath: destPath,
        mode: mode,
        folder: folder,
        sizeBytes: file.size,
        addedAt: DateTime.now(),
      );
      results.add(vaultFile);
    }

    // Add to in-memory state and persist
    _files.addAll(results);
    await _save();

    return results;
  }

  // ═══════════════════════════════════════════════════════════════════════
  // Process from device media (in-app browser) — encrypts AND deletes originals
  // ═══════════════════════════════════════════════════════════════════════

  /// Process files selected from the in-app media browser.
  /// Unlike [processFiles] which works on file_picker cache copies,
  /// this method works on actual device files and deletes the originals
  /// from the device + MediaStore so they become invisible in other apps.
  static Future<({List<VaultFile> files, int deleteFailures})>
      processFromPaths({
    required List<DeviceMediaFile> mediaFiles,
    required String folder,
    required String mode,
    void Function(int processed, int total)? onProgress,
  }) async {
    await ensureIndexWritable();
    final vaultDir = await _getVaultDirectory(folder);
    final results = <VaultFile>[];
    int deleteFailures = 0;

    for (final media in mediaFiles) {
      final sourceFile = File(media.path);
      if (!await sourceFile.exists()) continue;

      // Ensure the name has a proper extension — screen recordings on some
      // Android devices store only the app name (e.g. "Calculator") in
      // MediaStore DISPLAY_NAME with no file extension.  Without it the
      // vault cannot detect the file category and thumbnail generation fails.
      final fileName = _ensureExtension(media.name, media.mimeType);

      final id = _generateId();
      final destName = _generateVaultFileName(fileName, mode);
      final destPath = '${vaultDir.path}/$destName';

      // Streaming file-to-file encrypt keeps memory bounded for large videos.
      await CryptoService.encryptFileToFileAsync(
        inputPath: media.path,
        outputPath: destPath,
      );

      // Delete original from device + MediaStore
      final deleted = await MediaService.deleteFile(media.path);
      if (!deleted) deleteFailures++;

      final vaultFile = VaultFile(
        id: id,
        originalName: fileName,
        originalPath: media.path,
        vaultPath: destPath,
        mode: mode,
        folder: folder,
        sizeBytes: media.size,
        addedAt: DateTime.now(),
      );
      results.add(vaultFile);
      onProgress?.call(results.length, mediaFiles.length);
    }

    _files.addAll(results);
    await _save();
    return (files: results, deleteFailures: deleteFailures);
  }

  // ═══════════════════════════════════════════════════════════════════════
  // File Mode Change
  // ═══════════════════════════════════════════════════════════════════════

  /// Change a vault file's mode (e.g. from 'hidden' to 'encryption' or vice
  /// versa). The file data is already encrypted in both modes, so this just:
  /// 1. Renames the vault file with the new mode's naming scheme
  /// 2. Updates the record and persists
  static Future<VaultFile> changeFileMode(
      VaultFile file, String newMode) async {
    final vaultDir = await _getVaultDirectory(file.folder);
    final newName = _generateVaultFileName(file.originalName, newMode);
    final newPath = '${vaultDir.path}/$newName';

    // Rename the file on disk
    try {
      final f = File(file.vaultPath);
      if (await f.exists()) {
        await f.rename(newPath);
      }
    } catch (_) {
      // If rename fails, copy + delete
      try {
        final f = File(file.vaultPath);
        await f.copy(newPath);
        await f.delete();
      } catch (_) {}
    }

    // Create updated record
    final updated = file.copyWith(
      vaultPath: newPath,
      mode: newMode,
    );

    // Replace in memory
    final idx = _files.indexWhere((f) => f.id == file.id);
    if (idx != -1) {
      _files[idx] = updated;
    }
    await _save();

    return updated;
  }

  // ═══════════════════════════════════════════════════════════════════════
  // Move File to Another Folder
  // ═══════════════════════════════════════════════════════════════════════

  /// Move a file to a different vault folder.
  /// Moves the encrypted file on disk and updates the record.
  static Future<VaultFile> moveFileToFolder(
      VaultFile file, String newFolder) async {
    if (file.folder == newFolder) return file;

    final newDir = await _getVaultDirectory(newFolder);
    final fileName = file.vaultPath.split('/').last.split('\\').last;
    final newPath = '${newDir.path}/$fileName';

    // Move the file on disk
    try {
      final f = File(file.vaultPath);
      if (await f.exists()) {
        await f.rename(newPath);
      }
    } catch (_) {
      try {
        final f = File(file.vaultPath);
        await f.copy(newPath);
        await f.delete();
      } catch (_) {}
    }

    final updated = file.copyWith(
      vaultPath: newPath,
      folder: newFolder,
    );

    final idx = _files.indexWhere((f) => f.id == file.id);
    if (idx != -1) {
      _files[idx] = updated;
    }
    await _save();
    return updated;
  }

  // ═══════════════════════════════════════════════════════════════════════
  // Recycle Bin — Files
  // ═══════════════════════════════════════════════════════════════════════

  /// Soft-delete: move a file to the recycle bin.
  /// If the recycle bin is disabled, permanently deletes the file instead.
  /// Updates in-memory state immediately (for optimistic UI), then persists
  /// in the background so the caller doesn't block.
  static void removeFile(VaultFile file) {
    if (!SettingsService.getBool('recycleBinEnabled')) {
      permanentlyDeleteFile(file);
      return;
    }
    final idx = _files.indexWhere((f) => f.id == file.id);
    if (idx != -1) {
      _files[idx] = _files[idx].copyWith(
        isDeleted: true,
        deletedAt: () => DateTime.now(),
      );
      _save(); // fire-and-forget — no await
    }
  }

  /// Batch soft-delete multiple files with a single persistence write.
  /// If the recycle bin is disabled, permanently deletes all files instead.
  static void removeFiles(List<VaultFile> files) {
    if (!SettingsService.getBool('recycleBinEnabled')) {
      for (final file in files) {
        permanentlyDeleteFile(file);
      }
      return;
    }
    for (final file in files) {
      final idx = _files.indexWhere((f) => f.id == file.id);
      if (idx != -1) {
        _files[idx] = _files[idx].copyWith(
          isDeleted: true,
          deletedAt: () => DateTime.now(),
        );
      }
    }
    _save(); // single write for all files
  }

  /// Permanently delete a file from disk AND remove the record.
  /// In-memory state updates instantly; disk I/O runs in background.
  static void permanentlyDeleteFile(VaultFile file) {
    _files.removeWhere((f) => f.id == file.id);
    _save(); // persist record removal immediately

    // Delete the encrypted file and cached thumbnail from disk in background
    () async {
      try {
        final f = File(file.vaultPath);
        if (await f.exists()) await f.delete();
      } catch (_) {}
      // Clean up persisted video thumbnail cache
      try {
        final vaultDir = await VaultPathService.getVaultDir();
        final thumb = File('${vaultDir.path}/.thumbs/${file.id}.jpg');
        if (await thumb.exists()) await thumb.delete();
      } catch (_) {}
    }();
  }

  /// Restore a file from the recycle bin (un-delete).
  /// Updates in-memory state immediately, persists in background.
  static void restoreFile(VaultFile file) {
    final idx = _files.indexWhere((f) => f.id == file.id);
    if (idx != -1) {
      _files[idx] = _files[idx].copyWith(
        isDeleted: false,
        deletedAt: () => null,
      );
      _save(); // fire-and-forget
    }
  }

  /// Get all files currently in the recycle bin.
  static List<VaultFile> getRecycleBinFiles() {
    return _files.where((f) => f.isDeleted).toList();
  }

  /// Permanently delete ALL trashed files.
  /// Updates in-memory state immediately, then deletes physical files
  /// in the background.
  static void emptyRecycleBin() {
    final trashed = _files.where((f) => f.isDeleted).toList();

    // Update in-memory state immediately
    _files.removeWhere((f) => f.isDeleted);
    _notes.removeWhere((n) => n.isDeleted);
    _save(); // persist record changes

    // Delete physical files in background
    () async {
      for (final file in trashed) {
        try {
          final f = File(file.vaultPath);
          if (await f.exists()) await f.delete();
        } catch (_) {}
      }
    }();
  }

  /// Decrypt a vault file and write it to the Downloads folder, then remove
  /// it from the vault. This is the "Unhide / Restore to device" feature.
  static Future<String?> restoreFileToDevice(VaultFile file) async {
    try {
      // Read and decrypt the vault file
      final encryptedFile = File(file.vaultPath);
      if (!await encryptedFile.exists()) return null;

      // Try to restore to the original directory first, then fall back to
      // Downloads, then to application documents directory.
      Directory outputDir;
      if (file.originalPath.isNotEmpty) {
        final originalDir = File(file.originalPath).parent;
        if (await originalDir.exists()) {
          outputDir = originalDir;
        } else {
          outputDir = await _getDownloadsDir();
        }
      } else {
        outputDir = await _getDownloadsDir();
      }

      // Avoid overwriting: if file exists, add a numeric suffix
      String outputPath = '${outputDir.path}/${file.originalName}';
      int counter = 1;
      while (await File(outputPath).exists()) {
        final dotIndex = file.originalName.lastIndexOf('.');
        if (dotIndex != -1) {
          final name = file.originalName.substring(0, dotIndex);
          final ext = file.originalName.substring(dotIndex);
          outputPath = '${outputDir.path}/${name}_$counter$ext';
        } else {
          outputPath = '${outputDir.path}/${file.originalName}_$counter';
        }
        counter++;
      }

      await CryptoService.decryptFileToFileAsync(
        inputPath: file.vaultPath,
        outputPath: outputPath,
      );

      // Register the file in MediaStore so it's immediately visible
      // in gallery and file manager apps.
      await MediaService.scanFile(outputPath);

      // Delete encrypted file from vault
      try {
        await encryptedFile.delete();
      } catch (_) {}

      // Remove from records
      _files.removeWhere((f) => f.id == file.id);
      await _save();

      return outputPath;
    } catch (e) {
      debugPrint('FileService.restoreFileToDevice error: $e');
      return null;
    }
  }

  static Future<Directory> _getDownloadsDir() async {
    try {
      final dir = Directory('/storage/emulated/0/Download');
      if (await dir.exists()) return dir;
    } catch (_) {}
    return getApplicationDocumentsDirectory();
  }

  // ═══════════════════════════════════════════════════════════════════════
  // Notes
  // ═══════════════════════════════════════════════════════════════════════

  /// Get all active (non-deleted) notes.
  static List<VaultNote> getNotes() {
    return _notes.where((n) => !n.isDeleted).toList();
  }

  /// Create a new note and persist.
  static Future<VaultNote> createNote(String title, String content) async {
    final now = DateTime.now();
    final note = VaultNote(
      id: _generateId(),
      title: title,
      content: content,
      createdAt: now,
      updatedAt: now,
    );
    _notes.add(note);
    await _save();
    return note;
  }

  /// Update an existing note's title and/or content.
  static Future<VaultNote?> updateNote(
      String id, String title, String content) async {
    final idx = _notes.indexWhere((n) => n.id == id);
    if (idx == -1) return null;

    final updated = _notes[idx].copyWith(
      title: title,
      content: content,
      updatedAt: DateTime.now(),
    );
    _notes[idx] = updated;
    await _save();
    return updated;
  }

  /// Soft-delete a note (move to recycle bin).
  static void deleteNote(String id) {
    final idx = _notes.indexWhere((n) => n.id == id);
    if (idx != -1) {
      _notes[idx] = _notes[idx].copyWith(
        isDeleted: true,
        deletedAt: () => DateTime.now(),
      );
      _save();
    }
  }

  /// Permanently delete a note from records.
  static void permanentlyDeleteNote(String id) {
    _notes.removeWhere((n) => n.id == id);
    _save();
  }

  /// Restore a note from the recycle bin.
  static void restoreNote(String id) {
    final idx = _notes.indexWhere((n) => n.id == id);
    if (idx != -1) {
      _notes[idx] = _notes[idx].copyWith(
        isDeleted: false,
        deletedAt: () => null,
      );
      _save();
    }
  }

  /// Get all deleted (trashed) notes.
  static List<VaultNote> getDeletedNotes() {
    return _notes.where((n) => n.isDeleted).toList();
  }

  // ═══════════════════════════════════════════════════════════════════════
  // Orphaned File Recovery
  // ═══════════════════════════════════════════════════════════════════════

  /// Recover an orphaned .enc file by adding a tracking record for it.
  static void recoverOrphanedFile({
    required String vaultPath,
    required String originalName,
    required String folder,
    required int sizeBytes,
  }) {
    final file = VaultFile(
      id: _generateId(),
      originalName: originalName,
      originalPath: '',
      vaultPath: vaultPath,
      mode: 'encryption',
      folder: folder,
      sizeBytes: sizeBytes,
      addedAt: DateTime.now(),
    );
    _files.add(file);
    _save();
  }

  // ═══════════════════════════════════════════════════════════════════════
  // Encryption (AES-256 via CryptoService)
  // ═══════════════════════════════════════════════════════════════════════

  /// Decrypt a vault file. Public so screens can decrypt file data for viewing.
  /// Delegates to [CryptoService.decryptFileAsync] (AES-256-CBC) on a background
  /// isolate to avoid blocking the UI thread.
  static Future<Uint8List> decryptFileAsync(Uint8List data) =>
      CryptoService.decryptFileAsync(data);

  /// Synchronous decrypt — only use for small data.  Prefer [decryptFileAsync].
  static Uint8List decryptFile(Uint8List data) =>
      CryptoService.decryptFile(data);

  // ═══════════════════════════════════════════════════════════════════════
  // Internal Helpers
  // ═══════════════════════════════════════════════════════════════════════

  /// All vault files go into external storage under a hidden directory
  /// so they survive app uninstall. Files are AES-256 encrypted.
  static Future<Directory> _getVaultDirectory(String folder) async {
    final vaultDir = await VaultPathService.getVaultDir();
    final folderDir = Directory('${vaultDir.path}/$folder');
    if (!await folderDir.exists()) {
      await folderDir.create(recursive: true);
    }
    return folderDir;
  }

  /// MIME-type → extension mapping for files whose MediaStore DISPLAY_NAME
  /// has no extension (common for screen recordings).
  static const _mimeToExt = <String, String>{
    'video/mp4': '.mp4',
    'video/3gpp': '.3gp',
    'video/x-matroska': '.mkv',
    'video/webm': '.webm',
    'video/quicktime': '.mov',
    'video/avi': '.avi',
    'video/x-msvideo': '.avi',
    'video/x-flv': '.flv',
    'image/jpeg': '.jpg',
    'image/png': '.png',
    'image/gif': '.gif',
    'image/webp': '.webp',
    'image/bmp': '.bmp',
    'audio/mpeg': '.mp3',
    'audio/mp4': '.m4a',
    'audio/aac': '.aac',
    'audio/ogg': '.ogg',
    'audio/flac': '.flac',
    'audio/x-wav': '.wav',
  };

  /// Ensure [name] has a file extension. If it already contains a recognized
  /// extension, return as-is. Otherwise derive one from [mimeType].
  static String _ensureExtension(String name, String mimeType) {
    // Check if the name already has a recognized extension
    final dotIdx = name.lastIndexOf('.');
    if (dotIdx > 0 && dotIdx < name.length - 1) {
      final ext = name.substring(dotIdx + 1).toLowerCase();
      const known = {
        'mp4', 'mov', 'avi', 'mkv', 'webm', 'flv', '3gp',
        'jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp', 'svg',
        'mp3', 'wav', 'aac', 'flac', 'ogg', 'm4a', 'wma',
        'pdf', 'doc', 'docx', 'txt', 'rtf', 'odt',
        'zip', 'rar', '7z', 'tar', 'gz',
        'apk', 'exe', 'dmg', 'msi',
      };
      if (known.contains(ext)) return name;
    }

    // No recognized extension — try to derive from MIME type
    final ext = _mimeToExt[mimeType.toLowerCase()];
    if (ext != null) return '$name$ext';

    // Fallback: use generic sub-type from MIME (e.g. "video/mp4" → ".mp4")
    final slash = mimeType.indexOf('/');
    if (slash > 0 && slash < mimeType.length - 1) {
      final sub = mimeType.substring(slash + 1).toLowerCase();
      if (sub.isNotEmpty && !sub.contains(' ')) return '$name.$sub';
    }

    return name;
  }

  /// Generate a vault file name. Always uses `.enc` extension so no app
  /// can open it.
  /// - Encrypt mode: fully random name — can't guess original file
  /// - Hidden mode: includes a hash prefix — slightly easier to manage
  ///   internally, but still `.enc` and encrypted
  static String _generateVaultFileName(String originalName, String mode) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final rand = Random().nextInt(99999).toString().padLeft(5, '0');
    if (mode == 'encryption') {
      // Fully scrambled — no trace of original name
      return '${timestamp}_$rand.enc';
    }
    // Hidden — include a name hash for internal reference, still .enc
    final nameHash = originalName.hashCode.toUnsigned(32).toRadixString(16);
    return '${timestamp}_${nameHash}_$rand.enc';
  }

  // ═══════════════════════════════════════════════════════════════════════
  // UI Helpers
  // ═══════════════════════════════════════════════════════════════════════

  /// Show a snackbar reminding the user that file_picker copies are
  /// encrypted — the original still exists in their gallery.
  static void showOriginalFileWarning(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Files encrypted successfully. For full security, manually '
          'delete the originals from your gallery — the file picker '
          'works on copies, so originals remain on your device.',
        ),
        duration: const Duration(seconds: 6),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'GOT IT',
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }

  /// Show encryption/hidden mode explanation dialog.
  /// Updated to clarify that file_picker processes copies, not originals.
  static void showModeExplanation(BuildContext context, String mode) {
    final isEncrypt = mode == 'encryption';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              isEncrypt ? Icons.enhanced_encryption : Icons.visibility_off,
              color: AppTheme.primary,
              size: 24,
            ),
            const SizedBox(width: 10),
            Text(
              isEncrypt ? 'Encryption Mode' : 'Hidden Mode',
              style: TextStyle(
                color: AppTheme.onSurface,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        content: Text(
          isEncrypt
              ? '• File data is fully encrypted\n'
                '• Filename is scrambled — no trace of original name\n'
                '• Saved as .enc — cannot be opened by any app\n'
                '• Stored in app-private directory\n'
                '• Invisible to galleries & file managers\n'
                '• Even with "show hidden files" ON, file is unreadable garbage\n\n'
                '⚠ Note: The file picker works on a copy of your file. '
                'The original remains in your gallery. For full security, '
                'manually delete the original from your gallery after hiding.'
              : '• File data is fully encrypted (same as Encrypt)\n'
                '• Filename contains internal reference hash\n'
                '• Saved as .enc — cannot be opened by any app\n'
                '• Stored in app-private directory\n'
                '• Even with "show hidden files" ON, file is unreadable\n'
                '• Difference: easier to manage/restore inside vault\n\n'
                '⚠ Note: The file picker works on a copy of your file. '
                'The original remains in your gallery. For full security, '
                'manually delete the original from your gallery after hiding.',
          style: TextStyle(
            color: AppTheme.onSurfaceVariant,
            fontSize: 13,
            height: 1.7,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child:
                Text('GOT IT', style: TextStyle(color: AppTheme.primary)),
          ),
        ],
      ),
    );
  }
}
