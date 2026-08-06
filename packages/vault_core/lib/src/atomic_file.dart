import 'dart:io';
import 'dart:typed_data';

/// Crash-safe file replacement:
/// 1. write `<path>.tmp`, flush (fsync)
/// 2. move current `<path>` to `<path>.bak`
/// 3. rename `.tmp` → `<path>`
///
/// At every point at least one complete version exists on disk.
abstract final class AtomicFile {
  static void writeBytes(String path, Uint8List bytes, {bool keepBackup = true}) {
    final target = File(path);
    target.parent.createSync(recursive: true);
    final tmp = File('$path.tmp');
    final raf = tmp.openSync(mode: FileMode.writeOnly);
    try {
      raf.writeFromSync(bytes);
      raf.flushSync();
    } finally {
      raf.closeSync();
    }
    if (keepBackup && target.existsSync()) {
      final bak = File('$path.bak');
      // copy (not rename) so `path` never disappears even briefly.
      target.copySync(bak.path);
    }
    tmp.renameSync(path);
  }

  /// Returns the primary file's bytes, or the backup's if the primary is
  /// missing. Caller validates content and may call [readBackup] on failure.
  static Uint8List? read(String path) {
    final f = File(path);
    if (f.existsSync()) return f.readAsBytesSync();
    return readBackup(path);
  }

  static Uint8List? readBackup(String path) {
    final b = File('$path.bak');
    return b.existsSync() ? b.readAsBytesSync() : null;
  }
}
