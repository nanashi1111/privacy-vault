import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Single home for every decrypted (plaintext) temporary file the app writes:
/// `<getTemporaryDirectory()>/calcsafe_plain/`.
///
/// Files handed to other apps via the share sheet go in the `share/`
/// subfolder, which survives an on-lock purge for a short grace period so the
/// receiving app (which runs while we are backgrounded) can still read them.
class TempFileService {
  TempFileService._();

  static const _dirName = 'calcsafe_plain';
  static const _shareDirName = 'share';

  /// How long shared plaintext files may outlive a lock.
  static const shareGracePeriod = Duration(minutes: 2);

  static Timer? _deferredPurge;

  static Future<Directory> _root() async {
    final tmp = await getTemporaryDirectory();
    return Directory('${tmp.path}/$_dirName');
  }

  /// Directory for plaintext temp files (created on demand).
  static Future<Directory> plainDir() async {
    final dir = await _root();
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Directory for plaintext files handed to the share sheet.
  static Future<Directory> shareDir() async {
    final dir = Directory('${(await plainDir()).path}/$_shareDirName');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Strip path separators so a stored original name can't escape the dir.
  static String safeName(String name) {
    final cleaned = name.replaceAll(RegExp(r'[/\\]'), '_').trim();
    if (cleaned.isEmpty || cleaned == '.' || cleaned == '..') return 'file';
    return cleaned;
  }

  /// Delete every plaintext temp file now (startup, exit, explicit clear).
  static Future<void> purgeAll() async {
    _deferredPurge?.cancel();
    _deferredPurge = null;
    try {
      final dir = await _root();
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (e) {
      debugPrint('TempFileService.purgeAll error: $e');
    }
    await _purgeLegacyLocations();
  }

  /// Older versions wrote plaintext straight into the temp root as
  /// `share_*`, `vault_video_*` and `thumb_*`. Remove any leftovers.
  static Future<void> _purgeLegacyLocations() async {
    try {
      final tmp = await getTemporaryDirectory();
      if (!await tmp.exists()) return;
      final legacy = RegExp(r'[/\\](share_|vault_video_|thumb_)[^/\\]*$');
      await for (final entity in tmp.list()) {
        if (entity is File && legacy.hasMatch(entity.path)) {
          try {
            await entity.delete();
          } catch (_) {}
        }
      }
    } catch (e) {
      debugPrint('TempFileService legacy purge error: $e');
    }
  }

  /// Purge on vault lock: everything except the share folder is deleted
  /// immediately; the share folder is deleted after [shareGracePeriod]
  /// (and in any case at the next startup).
  static Future<void> purgeOnLock() async {
    try {
      final dir = await _root();
      if (await dir.exists()) {
        await for (final entity in dir.list()) {
          if (entity is Directory &&
              entity.path.endsWith('/$_shareDirName')) {
            continue;
          }
          try {
            await entity.delete(recursive: true);
          } catch (_) {}
        }
      }
    } catch (e) {
      debugPrint('TempFileService.purgeOnLock error: $e');
    }
    _deferredPurge?.cancel();
    _deferredPurge = Timer(shareGracePeriod, () {
      _deferredPurge = null;
      _purgeStaleShares();
    });
  }

  /// Delete shared files older than [shareGracePeriod] (newer ones belong to
  /// a share started after re-unlocking and are handled by the next purge).
  static Future<void> _purgeStaleShares() async {
    try {
      final dir = Directory('${(await _root()).path}/$_shareDirName');
      if (!await dir.exists()) return;
      final cutoff = DateTime.now().subtract(shareGracePeriod);
      await for (final entity in dir.list()) {
        try {
          final stat = await entity.stat();
          if (stat.modified.isBefore(cutoff)) {
            await entity.delete(recursive: true);
          }
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('TempFileService._purgeStaleShares error: $e');
    }
  }
}
