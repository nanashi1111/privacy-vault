import 'dart:async';
import 'dart:io';

/// Thrown when a persisted file exists but neither it nor its backup could be
/// read/parsed. Callers must NOT continue with empty data that would later
/// overwrite the (possibly recoverable) file.
class PersistedDataUnreadableException implements Exception {
  final String path;
  final Object? cause;
  const PersistedDataUnreadableException(this.path, [this.cause]);
  @override
  String toString() => 'PersistedDataUnreadableException($path): $cause';
}

/// Crash-safe text persistence.
///
/// Write: `<file>.tmp` (flushed) → previous `<file>` renamed to `<file>.bak`
/// → `<file>.tmp` renamed to `<file>`. Writes to the same path are
/// serialized so concurrent fire-and-forget saves can't interleave.
///
/// Read: `<file>`, then `<file>.bak`, then `<file>.tmp` (covers a crash
/// between the two renames). The first candidate that [parse] accepts wins.
class AtomicFile {
  AtomicFile._();

  static final Map<String, Future<void>> _queues = {};

  static String tmpPath(String path) => '$path.tmp';
  static String bakPath(String path) => '$path.bak';

  /// Atomically replace [path] with [content]. Throws on failure; the old
  /// file is left intact in that case.
  static Future<void> writeString(String path, String content) {
    final previous = _queues[path] ?? Future<void>.value();
    final next = previous
        .catchError((Object _) {})
        .then((_) => _writeNow(path, content));
    _queues[path] = next;
    // Drop the queue entry once idle so the map doesn't grow unbounded.
    next.whenComplete(() {
      if (identical(_queues[path], next)) _queues.remove(path);
    }).ignore();
    return next;
  }

  static Future<void> _writeNow(String path, String content) async {
    final target = File(path);
    final tmp = File(tmpPath(path));
    final parent = target.parent;
    if (!await parent.exists()) await parent.create(recursive: true);

    final raf = await tmp.open(mode: FileMode.writeOnly);
    try {
      await raf.writeString(content);
      await raf.flush();
    } finally {
      await raf.close();
    }

    if (await target.exists()) {
      await target.rename(bakPath(path));
    }
    await tmp.rename(path);
  }

  /// Load and parse [path] with fallbacks.
  ///
  /// Returns null when no candidate file exists at all (fresh install).
  /// Throws [PersistedDataUnreadableException] when at least one candidate
  /// exists but none could be read and parsed.
  static Future<T?> read<T>(String path, T Function(String content) parse) async {
    Object? firstError;
    var anyExists = false;
    for (final candidate in [path, bakPath(path), tmpPath(path)]) {
      final f = File(candidate);
      bool exists;
      try {
        exists = await f.exists();
      } catch (e) {
        firstError ??= e;
        anyExists = true;
        continue;
      }
      if (!exists) continue;
      anyExists = true;
      try {
        final content = await f.readAsString();
        if (content.trim().isEmpty) {
          throw const FormatException('File is empty');
        }
        return parse(content);
      } catch (e) {
        firstError ??= e;
      }
    }
    if (!anyExists) return null;
    throw PersistedDataUnreadableException(path, firstError);
  }
}
