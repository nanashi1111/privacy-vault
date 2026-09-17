import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:vault_core/vault_core.dart';

import 'app_config.dart';
import 'media_server.dart';
import 'platform_services.dart';

enum LockReason { manual, idle, systemLock, sleep, minimize, close, hotkey }

/// A background job shown in the task panel.
class VaultTask extends ChangeNotifier {
  VaultTask(this.title);
  final String title;
  String detail = '';
  double? progress; // null = indeterminate
  bool done = false;
  bool cancelled = false;
  String? error;

  void update({String? detail, double? progress}) {
    if (detail != null) this.detail = detail;
    this.progress = progress;
    notifyListeners();
  }

  void finish({String? error}) {
    done = true;
    this.error = error;
    progress = 1;
    notifyListeners();
  }
}

class ImportResult {
  final List<VaultItem> items = [];
  final List<String> importedSources = [];
  final List<String> failed = [];
}

/// Holds the unlocked vault and everything whose lifetime is bound to it.
class VaultSession extends ChangeNotifier {
  VaultSession(this.config);

  final AppConfig config;
  Vault? _vault;
  MediaServer? _media;
  bool isDecoy = false;
  Timer? _saveTimer;
  final tasks = ValueNotifier<List<VaultTask>>([]);

  /// Bumped on every data change so views can rebuild cheaply.
  final revision = ValueNotifier<int>(0);

  bool get isUnlocked => _vault?.isUnlocked ?? false;
  Vault get vault => _vault ?? (throw const VaultLockedException());
  MediaServer? get media => _media;

  // ───────────────────────────────────────── unlock / lock

  Future<void> _attach(Vault v, {bool decoy = false}) async {
    _vault = v;
    isDecoy = decoy;
    config.registerSuccess();
    try {
      v.cleanupPartials();
      if (v.purgeExpired(Duration(days: config.trashRetentionDays)) > 0) v.save();
    } catch (e) {
      debugPrint('post-unlock maintenance: $e');
    }
    _media = await MediaServer.start(v.path, _masterKeyForServer(v));
    notifyListeners();
  }

  Uint8List _masterKeyForServer(Vault v) => v.exportKeyForTrustedIsolate();

  /// Tries the primary vault, then the decoy vault. Throws
  /// [WrongCredentialsException] if neither opens.
  Future<void> unlockWithPassword(String password) async {
    final primary = config.primary;
    if (primary == null) throw const VaultNotFoundException('No vault configured');
    try {
      await _attach(await Vault.unlock(primary.path, password));
      return;
    } on WrongCredentialsException {
      final decoy = config.decoy;
      if (decoy != null && Vault.exists(decoy.path)) {
        try {
          await _attach(await Vault.unlock(decoy.path, password), decoy: true);
          return;
        } on WrongCredentialsException {
          // fall through
        }
      }
      config.registerFailure();
      rethrow;
    }
  }

  /// Calculator disguise: tries the PIN against the primary and decoy vaults
  /// in parallel. Returns false (never throws for a wrong PIN) so the
  /// calculator can keep behaving like a calculator.
  Future<bool> unlockWithPin(String pin) async {
    if (isUnlocked) return true;
    final primary = config.primary;
    if (primary == null || !Vault.isValidPin(pin)) return false;
    final decoy = config.decoy;
    Future<Vault?> attempt(String? path) async {
      if (path == null || !Vault.hasPinSlot(path)) return null;
      try {
        return await Vault.unlockWithPin(path, pin);
      } on WrongCredentialsException {
        return null;
      }
    }

    final results = await Future.wait([attempt(primary.path), attempt(decoy?.path)]);
    final real = results[0], fake = results[1];
    if (real != null) {
      fake?.lock();
      await _attach(real);
      return true;
    }
    if (fake != null) {
      await _attach(fake, decoy: true);
      return true;
    }
    config.registerFailure();
    return false;
  }

  Future<void> unlockWithRecovery(String code) async {
    final primary = config.primary!;
    try {
      await _attach(await Vault.unlockWithRecoveryCode(primary.path, code));
    } on WrongCredentialsException {
      config.registerFailure();
      rethrow;
    }
  }

  Future<bool> unlockWithBiometrics() async {
    final primary = config.primary;
    if (primary == null) return false;
    final v = await BiometricUnlock.instance.unlock(primary.path);
    if (v == null) return false;
    await _attach(v);
    return true;
  }

  /// Registers an already-unlocked vault (just created or restored) as the
  /// primary vault and attaches it.
  Future<void> adopt(Vault v, String label) async {
    config.addVault(KnownVault(path: v.path, label: label), makePrimary: true);
    await _attach(v);
  }

  Future<void> lock([LockReason reason = LockReason.manual]) async {
    final v = _vault;
    if (v == null) return;
    debugPrint('locking vault: ${reason.name}');
    _saveTimer?.cancel();
    try {
      if (v.isUnlocked) v.save();
    } catch (e) {
      debugPrint('save on lock failed: $e');
    }
    _media?.stop();
    _media = null;
    v.lock();
    _vault = null;
    isDecoy = false;
    tasks.value = [];
    await ClipboardGuard.clearIfOurs();
    await PlainTemp.wipe();
    notifyListeners();
  }

  // ───────────────────────────────────────── persistence

  /// Marks the index dirty: UI refreshes now, disk write is debounced.
  void changed() {
    revision.value++;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), saveNow);
  }

  void saveNow() {
    _saveTimer?.cancel();
    if (isUnlocked) vault.save();
  }

  // ───────────────────────────────────────── tasks

  VaultTask _startTask(String title) {
    final t = VaultTask(title);
    tasks.value = [...tasks.value, t];
    return t;
  }

  void dismissTask(VaultTask t) =>
      tasks.value = tasks.value.where((x) => x != t).toList();

  /// Imports files and directories (recursively, recreating the folder
  /// structure under [folderId]). Generates thumbnails for images.
  Future<ImportResult> importPaths(List<String> paths, {String? folderId}) async {
    final v = vault;
    final result = ImportResult();
    // Expand directories into (file, targetFolderId) pairs.
    final jobs = <(String, String?)>[];
    for (final path in paths) {
      final type = FileSystemEntity.typeSync(path);
      if (type == FileSystemEntityType.directory) {
        final rootFolder = v.createFolder(p.basename(path), parentId: folderId);
        final folders = <String, String>{'': rootFolder.id};
        final entries = Directory(path).listSync(recursive: true, followLinks: false)
          ..sort((a, b) => a.path.compareTo(b.path));
        for (final e in entries) {
          final rel = p.relative(e.path, from: path);
          if (p.split(rel).any((s) => s.startsWith('.'))) continue; // hidden
          if (e is Directory) {
            final parentRel = p.dirname(rel) == '.' ? '' : p.dirname(rel);
            folders[rel] = v
                .createFolder(p.basename(rel), parentId: folders[parentRel] ?? rootFolder.id)
                .id;
          } else if (e is File) {
            final parentRel = p.dirname(rel) == '.' ? '' : p.dirname(rel);
            jobs.add((e.path, folders[parentRel] ?? rootFolder.id));
          }
        }
      } else if (type == FileSystemEntityType.file) {
        jobs.add((path, folderId));
      } else {
        // e.g. a screenshot preview dragged from the floating thumbnail:
        // macOS may delete its temporary file before we get to read it.
        result.failed.add('${p.basename(path)} (file no longer exists)');
      }
    }
    if (jobs.isEmpty) {
      changed();
      return result;
    }

    final totalBytes = jobs.fold<int>(0, (s, j) => s + File(j.$1).lengthSync());
    final task = _startTask('Importing ${jobs.length} item${jobs.length == 1 ? '' : 's'}');
    var doneBytes = 0;
    for (var i = 0; i < jobs.length; i++) {
      if (task.cancelled || !isUnlocked) break;
      final (src, target) = jobs[i];
      task.update(
        detail: '${i + 1}/${jobs.length} · ${p.basename(src)}',
        progress: totalBytes == 0 ? null : doneBytes / totalBytes,
      );
      try {
        final base = doneBytes;
        final item = await v.importFile(src, folderId: target, onProgress: (d, t) {
          if (totalBytes > 0) task.update(progress: (base + d) / totalBytes);
        });
        doneBytes += item.size;
        result.items.add(item);
        result.importedSources.add(src);
        if (item.kind == ItemKind.image) await _makeThumbnail(v, item, src);
        if (i % 10 == 9) changed();
      } catch (e) {
        debugPrint('import failed for $src: $e');
        result.failed.add(e is FileSystemException
            ? '${p.basename(src)} (${e.osError?.message ?? e.message})'
            : p.basename(src));
      }
    }
    task.finish(
        error: result.failed.isEmpty ? null : '${result.failed.length} failed');
    changed();
    saveNow();
    Future.delayed(const Duration(seconds: 4), () => dismissTask(task));
    return result;
  }

  static const thumbSize = 360;

  Future<void> _makeThumbnail(Vault v, VaultItem item, String plainSourcePath) async {
    try {
      final bytes = await File(plainSourcePath).readAsBytes();
      final png = await _thumbnailPng(bytes);
      if (png == null) return;
      await v.setThumbnail(item, png.$1);
      item.width = png.$2;
      item.height = png.$3;
    } catch (e) {
      debugPrint('thumbnail failed for ${item.name}: $e');
    }
  }

  /// Returns (pngBytes, originalWidth, originalHeight).
  static Future<(Uint8List, int, int)?> _thumbnailPng(Uint8List bytes) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final desc = await ui.ImageDescriptor.encoded(buffer);
    final w = desc.width, h = desc.height;
    final scale = thumbSize / (w > h ? w : h);
    final codec = await desc.instantiateCodec(
      targetWidth: scale < 1 ? (w * scale).round() : w,
      targetHeight: scale < 1 ? (h * scale).round() : h,
    );
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
    frame.image.dispose();
    codec.dispose();
    desc.dispose();
    buffer.dispose();
    if (data == null) return null;
    return (data.buffer.asUint8List(), w, h);
  }

  Future<void> exportItems(List<VaultItem> items, String destDir) async {
    final v = vault;
    final task = _startTask('Exporting ${items.length} item${items.length == 1 ? '' : 's'}');
    final failed = <String>[];
    for (var i = 0; i < items.length; i++) {
      if (task.cancelled || !isUnlocked) break;
      final item = items[i];
      task.update(detail: item.name, progress: i / items.length);
      try {
        await v.exportItem(item, _uniquePath(destDir, item.name));
      } catch (e) {
        failed.add(item.name);
      }
    }
    task.finish(error: failed.isEmpty ? null : '${failed.length} failed');
    Future.delayed(const Duration(seconds: 4), () => dismissTask(task));
  }

  /// Decrypts to a private temp slot (wiped on lock) and returns the path.
  Future<String> exportToTemp(VaultItem item) async {
    final slot = await PlainTemp.newSlot();
    final out = p.join(slot.path, item.name);
    await vault.exportItem(item, out);
    return out;
  }

  static String _uniquePath(String dir, String name) {
    var candidate = p.join(dir, name);
    var n = 1;
    while (File(candidate).existsSync() || Directory(candidate).existsSync()) {
      candidate = p.join(dir, '${p.basenameWithoutExtension(name)} ($n)${p.extension(name)}');
      n++;
    }
    return candidate;
  }

  Future<VaultTask> runTask(String title, Future<void> Function(VaultTask t) body) async {
    final t = _startTask(title);
    try {
      await body(t);
      t.finish();
    } catch (e) {
      t.finish(error: '$e');
      rethrow;
    } finally {
      Future.delayed(const Duration(seconds: 5), () => dismissTask(t));
    }
    return t;
  }
}
