import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'atomic_file.dart';

/// Thrown when the vault directory cannot be accessed because the OS has not
/// granted the required storage permission.
class VaultStorageException implements Exception {
  const VaultStorageException();
  @override
  String toString() => 'Vault storage access denied';
}

/// Single source of truth for the vault data directory.
///
/// All vault files (encrypted files, database, settings, thumbnails, etc.)
/// are stored under `/storage/emulated/0/.calcsafe_not_delete/.vault_data/`.
///
/// This is **shared external storage** so it survives app uninstall.
/// Files are AES-256 encrypted, so visibility to other apps is not a concern.
class VaultPathService {
  VaultPathService._();

  static const _externalFolder = '.calcsafe_not_delete';
  static const _vaultSubfolder = '.vault_data';

  static Directory? _cachedDir;

  /// Verify the OS has granted us write access to the vault location.
  ///
  /// On Android 11+ that is `MANAGE_EXTERNAL_STORAGE`; on Android ≤10 the
  /// legacy `WRITE_EXTERNAL_STORAGE` is sufficient (the manage-storage
  /// permission reports as restricted on those API levels).
  ///
  /// When [requestIfMissing] is true (default) the user is prompted; on
  /// Android 11+ this opens the system "All files access" Settings page, so
  /// pass false from non-interactive contexts (e.g. startup migration).
  ///
  /// Throws [VaultStorageException] if access cannot be obtained.
  static Future<void> ensureStorageAccess({bool requestIfMissing = true}) async {
    if (!Platform.isAndroid) return;

    final manageStatus = await Permission.manageExternalStorage.status;
    final isLegacyAndroid = manageStatus.isRestricted;

    final permission = isLegacyAndroid
        ? Permission.storage
        : Permission.manageExternalStorage;

    var status = isLegacyAndroid
        ? await Permission.storage.status
        : manageStatus;

    if (status.isGranted) return;
    if (!requestIfMissing) throw const VaultStorageException();

    status = await permission.request();
    if (!status.isGranted) throw const VaultStorageException();
  }

  /// The root vault data directory.
  /// e.g. `/storage/emulated/0/.calcsafe_not_delete/.vault_data/`
  ///
  /// Throws [VaultStorageException] if storage permission is denied.
  static Future<Directory> getVaultDir({bool requestIfMissing = true}) async {
    if (_cachedDir != null) return _cachedDir!;
    await ensureStorageAccess(requestIfMissing: requestIfMissing);
    final dir = Directory('/storage/emulated/0/$_externalFolder/$_vaultSubfolder');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _cachedDir = dir;
    return dir;
  }

  /// Migrate data from old internal storage to new external storage.
  /// Call once at app startup. No-op if already migrated or no old data exists.
  static Future<void> migrateIfNeeded() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final oldDir = Directory('${appDir.path}/.vault_data');

      if (!await oldDir.exists()) return; // nothing to migrate

      // Check if old dir has any content
      final hasContent = await oldDir.list().any((_) => true);
      if (!hasContent) return;

      final newDir = await getVaultDir(requestIfMissing: false);

      // Check if we already have data in the new location
      final newDbFile = File('${newDir.path}/vault_db.json');
      if (await newDbFile.exists()) {
        // Already migrated — clean up old dir
        debugPrint('VaultPathService: new location already has data, skipping migration');
        await _cleanupOldDir(oldDir);
        return;
      }

      debugPrint('VaultPathService: migrating from internal to external storage...');

      // Copy everything from old to new
      int count = 0;
      await for (final entity in oldDir.list(recursive: true)) {
        if (entity is File) {
          final relativePath = entity.path.substring(oldDir.path.length + 1);
          final destFile = File('${newDir.path}/$relativePath');
          await destFile.parent.create(recursive: true);
          await entity.copy(destFile.path);
          count++;
        }
      }

      debugPrint('VaultPathService: migrated $count files');

      // Update vaultPath references in vault_db.json to point to new location
      final dbFile = File('${newDir.path}/vault_db.json');
      if (await dbFile.exists()) {
        var content = await dbFile.readAsString();
        // Replace old internal path with new external path
        final oldPrefix = '${appDir.path}/.vault_data';
        final newPrefix = newDir.path;
        content = content.replaceAll(oldPrefix, newPrefix);
        // Also handle Windows-style escaped paths in JSON
        content = content.replaceAll(
          oldPrefix.replaceAll('/', '\\/'),
          newPrefix.replaceAll('/', '\\/'),
        );
        await AtomicFile.writeString(dbFile.path, content);
      }

      // Clean up old directory
      await _cleanupOldDir(oldDir);

      debugPrint('VaultPathService: migration complete');
    } catch (e) {
      debugPrint('VaultPathService: migration error: $e');
      // Don't crash — if migration fails, old data is still intact
    }
  }

  static Future<void> _cleanupOldDir(Directory oldDir) async {
    try {
      if (await oldDir.exists()) {
        await oldDir.delete(recursive: true);
      }
    } catch (e) {
      debugPrint('VaultPathService: cleanup error: $e');
    }
  }
}
