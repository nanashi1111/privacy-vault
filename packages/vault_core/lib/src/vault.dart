import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import 'atomic_file.dart';
import 'blob.dart';
import 'crypto.dart';
import 'errors.dart';
import 'header.dart';
import 'models.dart';
import 'recovery_code.dart';

typedef ProgressCallback = void Function(int done, int total);

class VaultCreation {
  VaultCreation(this.vault, this.recoveryCode);
  final Vault vault;

  /// Show once to the user; never stored anywhere.
  final String recoveryCode;
}

class IntegrityReport {
  IntegrityReport({
    required this.checked,
    required this.missing,
    required this.corrupt,
    required this.orphanBlobs,
  });
  final int checked;
  final List<VaultItem> missing;
  final List<VaultItem> corrupt;
  final List<String> orphanBlobs;
  bool get ok => missing.isEmpty && corrupt.isEmpty;
}

/// An unlocked Privacy Vault (format v2).
///
/// On-disk layout:
/// ```
/// vault.json            header: version, vault id, key slots (no user data)
/// index.pvb (+ .bak)    encrypted VaultIndex (names, folders, notes, prefs)
/// blobs/ab/<id>.pvb     encrypted file contents
/// thumbs/ab/<id>.pvb    encrypted thumbnails
/// .lock                 held exclusively while unlocked
/// ```
class Vault {
  Vault._(this.dir, this.header, this._masterKey, this.index, this._lock);

  static const indexFileName = 'index.pvb';
  static const lockFileName = '.lock';
  static final Set<String> _openInProcess = {};

  final Directory dir;
  VaultHeader header;
  Uint8List? _masterKey;
  VaultIndex index;
  RandomAccessFile? _lock;

  bool get isUnlocked => _masterKey != null;
  String get path => dir.path;
  String get vaultId => header.vaultId;

  Uint8List get _key {
    final k = _masterKey;
    if (k == null) throw const VaultLockedException();
    return k;
  }

  /// Copy of the master key for handing to an isolate.
  Uint8List _keyCopy() => Uint8List.fromList(_key);

  /// A copy of the master key for a long-lived worker isolate owned by the
  /// app (e.g. the media streaming server). The caller must wipe it and
  /// terminate the worker when the vault locks.
  Uint8List exportKeyForTrustedIsolate() => _keyCopy();

  // ───────────────────────────────────────────────────────── discovery

  static bool exists(String dirPath) =>
      File(p.join(dirPath, VaultHeader.fileName)).existsSync();

  static VaultHeader readHeader(String dirPath) {
    final f = File(p.join(dirPath, VaultHeader.fileName));
    if (!f.existsSync()) {
      throw VaultNotFoundException('No vault at $dirPath');
    }
    try {
      return VaultHeader.fromJson(
          (jsonDecode(f.readAsStringSync()) as Map).cast<String, dynamic>());
    } on VaultException {
      rethrow;
    } catch (e) {
      throw VaultCorruptedException('unreadable header: $e');
    }
  }

  // ───────────────────────────────────────────────────────── create / unlock

  static Future<VaultCreation> create(
    String dirPath,
    String password, {
    KdfParams passwordKdf = KdfParams.password,
    KdfParams recoveryKdf = KdfParams.recovery,
  }) async {
    if (password.isEmpty) throw ArgumentError('empty password');
    final d = Directory(dirPath);
    if (d.existsSync()) {
      if (exists(dirPath)) {
        throw VaultNotFoundException('A vault already exists at $dirPath');
      }
      final visible = d
          .listSync()
          .where((e) => !p.basename(e.path).startsWith('.'))
          .toList();
      if (visible.isNotEmpty) {
        throw VaultNotFoundException('Folder is not empty: $dirPath');
      }
    } else {
      d.createSync(recursive: true);
    }

    final vaultId = randomId();
    final recovery = RecoveryCode.generate();
    final recoveryNorm = RecoveryCode.normalize(recovery);

    final result = await Isolate.run(() {
      final master = VaultCrypto.randomBytes(32);
      final pSalt = VaultCrypto.randomBytes(16);
      final rSalt = VaultCrypto.randomBytes(16);
      final pKek = KeySlot.deriveKek(password, pSalt, passwordKdf);
      final rKek = KeySlot.deriveKek(recoveryNorm, rSalt, recoveryKdf);
      final slots = [
        KeySlot.wrap(
            vaultId: vaultId,
            type: SlotType.password,
            masterKey: master,
            kek: pKek,
            kdf: passwordKdf,
            salt: pSalt),
        KeySlot.wrap(
            vaultId: vaultId,
            type: SlotType.recovery,
            masterKey: master,
            kek: rKek,
            kdf: recoveryKdf,
            salt: rSalt),
      ];
      VaultCrypto.wipe(pKek);
      VaultCrypto.wipe(rKek);
      return (master, slots.map((s) => s.toJson()).toList());
    });

    final header = VaultHeader(
      version: VaultHeader.currentVersion,
      vaultId: vaultId,
      createdAt: DateTime.now(),
      slots: result.$2.map(KeySlot.fromJson).toList(),
    );
    final lock = _acquireLock(dirPath);
    final v = Vault._(d, header, result.$1, VaultIndex(), lock);
    v._writeHeader();
    v.save();
    return VaultCreation(v, recovery);
  }

  static Future<Vault> unlock(String dirPath, String password) =>
      _unlockWithSecret(dirPath, password, SlotType.password);

  /// Unlock with the numeric PIN used by the calculator disguise.
  static Future<Vault> unlockWithPin(String dirPath, String pin) =>
      _unlockWithSecret(dirPath, pin, SlotType.pin);

  /// Whether the vault at [dirPath] has a PIN slot (no secrets needed).
  static bool hasPinSlot(String dirPath) {
    try {
      return readHeader(dirPath).slots.any((s) => s.type == SlotType.pin);
    } on VaultException {
      return false;
    }
  }

  static bool isValidPin(String pin) => RegExp(r'^\d{4,8}$').hasMatch(pin);

  static Future<Vault> unlockWithRecoveryCode(String dirPath, String code) =>
      _unlockWithSecret(dirPath, RecoveryCode.normalize(code), SlotType.recovery);

  /// Unlock with a raw 32-byte key previously returned by [enrollDeviceKey]
  /// (stored in the OS keychain behind biometrics).
  static Future<Vault> unlockWithDeviceKey(
      String dirPath, Uint8List deviceKek) async {
    final header = readHeader(dirPath);
    for (final s in header.slots.where((s) => s.type == SlotType.device)) {
      try {
        final master = s.unwrap(header.vaultId, deviceKek);
        return _open(dirPath, header, master);
      } on VaultCorruptedException {
        continue;
      }
    }
    throw const WrongCredentialsException();
  }

  static Future<Vault> _unlockWithSecret(
      String dirPath, String secret, SlotType type) async {
    final header = readHeader(dirPath);
    final slots = header.slots.where((s) => s.type == type).toList();
    if (slots.isEmpty) throw const WrongCredentialsException();
    final vaultId = header.vaultId;
    final slotJson = slots.map((s) => s.toJson()).toList();
    final master = await Isolate.run(() {
      for (final j in slotJson) {
        final s = KeySlot.fromJson(j);
        final kek = KeySlot.deriveKek(secret, s.salt, s.kdf!);
        try {
          return s.unwrap(vaultId, kek);
        } on VaultCorruptedException {
          continue;
        } finally {
          VaultCrypto.wipe(kek);
        }
      }
      return null;
    });
    if (master == null) throw const WrongCredentialsException();
    return _open(dirPath, header, master);
  }

  static Vault _open(String dirPath, VaultHeader header, Uint8List master) {
    final lock = _acquireLock(dirPath);
    try {
      final index = _loadIndex(dirPath, master);
      return Vault._(Directory(dirPath), header, master, index, lock);
    } catch (_) {
      _releaseLock(dirPath, lock);
      VaultCrypto.wipe(master);
      rethrow;
    }
  }

  static VaultIndex _loadIndex(String dirPath, Uint8List master) {
    final path = p.join(dirPath, indexFileName);
    VaultIndex decode(Uint8List bytes) => VaultIndex.fromJson(
        (jsonDecode(utf8.decode(BlobCodec.decryptBytes(master, bytes))) as Map)
            .cast<String, dynamic>());
    final primary = File(path).existsSync() ? File(path).readAsBytesSync() : null;
    if (primary != null) {
      try {
        return decode(primary);
      } catch (_) {
        // fall through to backup
      }
    }
    final bak = AtomicFile.readBackup(path);
    if (bak != null) {
      final idx = decode(bak); // throws if also corrupt — never return empty
      AtomicFile.writeBytes(path, bak, keepBackup: false);
      return idx;
    }
    if (primary == null) return VaultIndex(); // brand-new vault
    throw const VaultCorruptedException('index and its backup are unreadable');
  }

  static RandomAccessFile _acquireLock(String dirPath) {
    final canonical = p.canonicalize(dirPath);
    if (_openInProcess.contains(canonical)) throw const VaultInUseException();
    final raf =
        File(p.join(dirPath, lockFileName)).openSync(mode: FileMode.write);
    try {
      raf.lockSync(FileLock.exclusive);
    } on FileSystemException {
      raf.closeSync();
      throw const VaultInUseException();
    }
    _openInProcess.add(canonical);
    return raf;
  }

  static void _releaseLock(String dirPath, RandomAccessFile? raf) {
    _openInProcess.remove(p.canonicalize(dirPath));
    if (raf == null) return;
    try {
      raf.unlockSync();
      raf.closeSync();
    } catch (_) {}
  }

  /// Wipes the master key and releases the lock. The object is unusable after.
  void lock() {
    VaultCrypto.wipe(_masterKey);
    _masterKey = null;
    index = VaultIndex();
    _releaseLock(dir.path, _lock);
    _lock = null;
  }

  // ───────────────────────────────────────────────────────── persistence

  void _writeHeader() => AtomicFile.writeBytes(
      p.join(dir.path, VaultHeader.fileName), utf8.encode(header.encode()));

  /// Encrypts and atomically persists the index.
  void save() {
    index.revision++;
    final json = utf8.encode(jsonEncode(index.toJson()));
    AtomicFile.writeBytes(
        p.join(dir.path, indexFileName), BlobCodec.encryptBytes(_key, json));
  }

  String _abs(String rel) => p.join(dir.path, rel);

  // ───────────────────────────────────────────────────────── key slots

  Future<void> changePassword(String newPassword,
      {KdfParams kdf = KdfParams.password}) async {
    if (newPassword.isEmpty) throw ArgumentError('empty password');
    final master = _keyCopy();
    final id = header.vaultId;
    final slotJson = await Isolate.run(() {
      final salt = VaultCrypto.randomBytes(16);
      final kek = KeySlot.deriveKek(newPassword, salt, kdf);
      final s = KeySlot.wrap(
          vaultId: id,
          type: SlotType.password,
          masterKey: master,
          kek: kek,
          kdf: kdf,
          salt: salt);
      VaultCrypto.wipe(kek);
      VaultCrypto.wipe(master);
      return s.toJson();
    });
    header.slots
      ..removeWhere((s) => s.type == SlotType.password)
      ..add(KeySlot.fromJson(slotJson));
    _writeHeader();
  }

  /// Checks [password] against the password slot(s) without changing state
  /// (re-authentication before sensitive actions). Runs Argon2id off-thread.
  Future<bool> verifyPassword(String password) async {
    final id = header.vaultId;
    final slotJson = header.slots
        .where((s) => s.type == SlotType.password)
        .map((s) => s.toJson())
        .toList();
    return Isolate.run(() {
      for (final j in slotJson) {
        final s = KeySlot.fromJson(j);
        final kek = KeySlot.deriveKek(password, s.salt, s.kdf!);
        try {
          VaultCrypto.wipe(s.unwrap(id, kek));
          return true;
        } on VaultCorruptedException {
          continue;
        } finally {
          VaultCrypto.wipe(kek);
        }
      }
      return false;
    });
  }

  /// Replaces the recovery slot; returns the new code (show once).
  Future<String> resetRecoveryCode({KdfParams kdf = KdfParams.recovery}) async {
    final code = RecoveryCode.generate();
    final norm = RecoveryCode.normalize(code);
    final master = _keyCopy();
    final id = header.vaultId;
    final slotJson = await Isolate.run(() {
      final salt = VaultCrypto.randomBytes(16);
      final kek = KeySlot.deriveKek(norm, salt, kdf);
      final s = KeySlot.wrap(
          vaultId: id,
          type: SlotType.recovery,
          masterKey: master,
          kek: kek,
          kdf: kdf,
          salt: salt);
      VaultCrypto.wipe(kek);
      VaultCrypto.wipe(master);
      return s.toJson();
    });
    header.slots
      ..removeWhere((s) => s.type == SlotType.recovery)
      ..add(KeySlot.fromJson(slotJson));
    _writeHeader();
    return code;
  }

  bool get hasPin => header.slots.any((s) => s.type == SlotType.pin);

  /// Adds or replaces the PIN slot (4–8 digits) for the calculator disguise.
  Future<void> setPin(String pin, {KdfParams kdf = KdfParams.pin}) async {
    if (!isValidPin(pin)) throw ArgumentError('PIN must be 4-8 digits');
    final master = _keyCopy();
    final id = header.vaultId;
    final slotJson = await Isolate.run(() {
      final salt = VaultCrypto.randomBytes(16);
      final kek = KeySlot.deriveKek(pin, salt, kdf);
      final s = KeySlot.wrap(
          vaultId: id, type: SlotType.pin, masterKey: master, kek: kek, kdf: kdf, salt: salt);
      VaultCrypto.wipe(kek);
      VaultCrypto.wipe(master);
      return s.toJson();
    });
    header.slots
      ..removeWhere((s) => s.type == SlotType.pin)
      ..add(KeySlot.fromJson(slotJson));
    _writeHeader();
  }

  void removePin() {
    header.slots.removeWhere((s) => s.type == SlotType.pin);
    _writeHeader();
  }

  bool get hasDeviceKey => header.slots.any((s) => s.type == SlotType.device);

  /// Adds (replacing any existing) a device slot with a fresh random KEK and
  /// returns that KEK for storage in the OS keychain.
  Uint8List enrollDeviceKey() {
    final kek = VaultCrypto.randomBytes(32);
    header.slots
      ..removeWhere((s) => s.type == SlotType.device)
      ..add(KeySlot.wrap(
          vaultId: header.vaultId,
          type: SlotType.device,
          masterKey: _key,
          kek: kek));
    _writeHeader();
    return kek;
  }

  void removeDeviceKey() {
    header.slots.removeWhere((s) => s.type == SlotType.device);
    _writeHeader();
  }

  // ───────────────────────────────────────────────────────── items

  List<VaultItem> get activeItems =>
      index.items.where((i) => !i.isDeleted).toList();
  List<VaultItem> get trashedItems =>
      index.items.where((i) => i.isDeleted).toList();

  VaultItem? itemById(String id) {
    for (final i in index.items) {
      if (i.id == id) return i;
    }
    return null;
  }

  /// Encrypts [sourcePath] into the vault (background isolate). Does not
  /// touch the original. Call [save] afterwards (batched imports save once).
  Future<VaultItem> importFile(
    String sourcePath, {
    String? folderId,
    String? name,
    ProgressCallback? onProgress,
  }) async {
    final src = File(sourcePath);
    final stat = src.statSync();
    final id = randomId();
    final item = VaultItem(
      id: id,
      name: name ?? p.basename(sourcePath),
      folderId: folderId,
      size: stat.size,
      addedAt: DateTime.now(),
      modifiedAt: stat.modified,
    );
    final key = _keyCopy();
    final out = _abs(item.blobPath);
    final total = stat.size;
    await _runWithProgress(_encryptJob(key, sourcePath, out),
        onProgress == null ? null : _bindTotal(onProgress, total));
    onProgress?.call(total, total);
    index.items.add(item);
    return item;
  }

  Future<VaultItem> importBytes(String name, Uint8List data,
      {String? folderId}) async {
    final item = VaultItem(
      id: randomId(),
      name: name,
      folderId: folderId,
      size: data.length,
      addedAt: DateTime.now(),
    );
    final key = _keyCopy();
    final out = _abs(item.blobPath);
    await Isolate.run(() {
      try {
        BlobCodec.encryptSourceToFile(key, BytesByteSource(data), out);
      } finally {
        VaultCrypto.wipe(key);
      }
    });
    index.items.add(item);
    return item;
  }

  /// Encrypts whatever [openSource] yields (called inside the worker
  /// isolate, so it must only capture sendable values such as paths/keys).
  Future<VaultItem> importFromSource(
    ByteSource Function() openSource, {
    required String name,
    String? folderId,
    DateTime? addedAt,
    DateTime? modifiedAt,
    DateTime? deletedAt,
  }) async {
    final id = randomId();
    final key = _keyCopy();
    final out = _abs(VaultItem.blobPathFor(id));
    final size = await Isolate.run(() {
      final s = openSource();
      try {
        return BlobCodec.encryptSourceToFile(key, s, out);
      } finally {
        s.close();
        VaultCrypto.wipe(key);
      }
    });
    final item = VaultItem(
      id: id,
      name: name,
      folderId: folderId,
      size: size,
      addedAt: addedAt ?? DateTime.now(),
      modifiedAt: modifiedAt,
      deletedAt: deletedAt,
    );
    index.items.add(item);
    return item;
  }

  /// Synchronous random-access reader (caller must `close()`).
  BlobReader openItem(VaultItem item) =>
      BlobReader.open(_key, _abs(item.blobPath));

  Future<Uint8List> readItemBytes(VaultItem item) {
    final key = _keyCopy();
    final path = _abs(item.blobPath);
    return Isolate.run(() {
      final r = BlobReader.open(key, path);
      try {
        return Uint8List.fromList(r.readAll());
      } finally {
        r.close();
        VaultCrypto.wipe(key);
      }
    });
  }

  /// Decrypts an item to [destPath] (written via `.part` + rename).
  Future<void> exportItem(VaultItem item, String destPath,
      {ProgressCallback? onProgress}) async {
    final key = _keyCopy();
    final path = _abs(item.blobPath);
    final total = item.size;
    await _runWithProgress(_exportJob(key, path, destPath),
        onProgress == null ? null : _bindTotal(onProgress, total));
    onProgress?.call(total, total);
  }

  Future<void> setThumbnail(VaultItem item, Uint8List imageBytes) async {
    final key = _keyCopy();
    final out = _abs(item.thumbPath);
    await Isolate.run(() {
      try {
        BlobCodec.encryptSourceToFile(key, BytesByteSource(imageBytes), out);
      } finally {
        VaultCrypto.wipe(key);
      }
    });
    item.hasThumb = true;
  }

  Uint8List? readThumbnailSync(VaultItem item) {
    if (!item.hasThumb) return null;
    final f = File(_abs(item.thumbPath));
    if (!f.existsSync()) return null;
    try {
      return BlobCodec.decryptBytes(_key, f.readAsBytesSync());
    } on VaultException {
      return null;
    }
  }

  void renameItem(VaultItem item, String newName) {
    final n = newName.trim();
    if (n.isEmpty) return;
    item.name = n;
  }

  void moveItems(Iterable<VaultItem> items, String? folderId) {
    for (final i in items) {
      i.folderId = folderId;
    }
  }

  void trashItems(Iterable<VaultItem> items) {
    final now = DateTime.now();
    for (final i in items) {
      i.deletedAt = now;
    }
  }

  void restoreItems(Iterable<VaultItem> items) {
    final folderIds = index.folders.map((f) => f.id).toSet();
    for (final i in items) {
      i.deletedAt = null;
      if (i.folderId != null && !folderIds.contains(i.folderId)) {
        i.folderId = null; // its folder was deleted meanwhile
      }
    }
  }

  /// Permanently removes items and their blobs/thumbnails.
  void purgeItems(Iterable<VaultItem> items) {
    final ids = items.map((e) => e.id).toSet();
    for (final i in index.items.where((i) => ids.contains(i.id))) {
      for (final rel in [i.blobPath, i.thumbPath]) {
        final f = File(_abs(rel));
        if (f.existsSync()) f.deleteSync();
      }
    }
    index.items.removeWhere((i) => ids.contains(i.id));
  }

  void emptyTrash() {
    purgeItems(trashedItems);
    index.notes.removeWhere((n) => n.isDeleted);
  }

  /// Purges trash entries older than [maxAge]. Returns how many were removed.
  int purgeExpired(Duration maxAge) {
    final cutoff = DateTime.now().subtract(maxAge);
    final old = trashedItems.where((i) => i.deletedAt!.isBefore(cutoff)).toList();
    purgeItems(old);
    final before = index.notes.length;
    index.notes.removeWhere((n) => n.isDeleted && n.deletedAt!.isBefore(cutoff));
    return old.length + before - index.notes.length;
  }

  // ───────────────────────────────────────────────────────── folders

  VaultFolder createFolder(String name, {String? parentId}) {
    final f = VaultFolder(
      id: randomId(),
      name: name.trim().isEmpty ? 'New folder' : name.trim(),
      parentId: parentId,
      createdAt: DateTime.now(),
    );
    index.folders.add(f);
    return f;
  }

  VaultFolder? folderById(String? id) {
    if (id == null) return null;
    for (final f in index.folders) {
      if (f.id == id) return f;
    }
    return null;
  }

  List<VaultFolder> childFolders(String? parentId) =>
      index.folders.where((f) => f.parentId == parentId).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  /// Folder ids of [folderId] and all descendants.
  Set<String> folderSubtree(String folderId) {
    final out = <String>{folderId};
    var grew = true;
    while (grew) {
      grew = false;
      for (final f in index.folders) {
        if (f.parentId != null && out.contains(f.parentId) && out.add(f.id)) {
          grew = true;
        }
      }
    }
    return out;
  }

  /// Moving a folder into its own subtree is rejected.
  bool moveFolder(VaultFolder folder, String? newParentId) {
    if (newParentId != null && folderSubtree(folder.id).contains(newParentId)) {
      return false;
    }
    folder.parentId = newParentId;
    return true;
  }

  /// Deletes a folder subtree; its items go to the trash. Returns item count.
  int deleteFolder(VaultFolder folder) {
    final ids = folderSubtree(folder.id);
    final items =
        activeItems.where((i) => i.folderId != null && ids.contains(i.folderId));
    final list = items.toList();
    trashItems(list);
    index.folders.removeWhere((f) => ids.contains(f.id));
    return list.length;
  }

  // ───────────────────────────────────────────────────────── notes

  VaultNote createNote({String title = '', String content = ''}) {
    final now = DateTime.now();
    final n = VaultNote(
        id: randomId(),
        title: title,
        content: content,
        createdAt: now,
        updatedAt: now);
    index.notes.add(n);
    return n;
  }

  void updateNote(VaultNote note, {String? title, String? content, bool? pinned}) {
    if (title != null) note.title = title;
    if (content != null) note.content = content;
    if (pinned != null) note.pinned = pinned;
    note.updatedAt = DateTime.now();
  }

  void trashNote(VaultNote n) => n.deletedAt = DateTime.now();
  void restoreNote(VaultNote n) => n.deletedAt = null;
  void purgeNote(VaultNote n) => index.notes.removeWhere((x) => x.id == n.id);

  // ───────────────────────────────────────────────────────── integrity

  /// Decrypts every blob to verify tags; finds missing blobs and orphans.
  Future<IntegrityReport> verify({ProgressCallback? onProgress}) async {
    final key = _keyCopy();
    final root = dir.path;
    final entries = index.items.map((i) => (i.id, i.blobPath)).toList();
    final total = entries.length;
    final res = await _runWithProgress(_verifyJob(key, root, entries),
        onProgress == null ? null : _bindTotal(onProgress, total), every: 1);
    final byId = {for (final i in index.items) i.id: i};
    return IntegrityReport(
      checked: total,
      missing: res.$1.map((id) => byId[id]!).toList(),
      corrupt: res.$2.map((id) => byId[id]!).toList(),
      orphanBlobs: res.$3,
    );
  }

  /// Removes leftovers of interrupted writes (`*.part`, `*.tmp`).
  void cleanupPartials() {
    for (final e in dir.listSync(recursive: true)) {
      if (e is File && (e.path.endsWith('.part') || e.path.endsWith('.tmp'))) {
        try {
          e.deleteSync();
        } catch (_) {}
      }
    }
  }
}

typedef _Job<T> = T Function(void Function(int done) report);

// Isolate jobs are built by top-level functions so their closure context
// holds only sendable values (keys, paths). A closure created inside an
// instance method shares one context with every other closure in that
// method — including UI callbacks that reach timers, ports or `this`.

_Job<void> _encryptJob(Uint8List key, String src, String out) => (report) {
      try {
        BlobCodec.encryptFile(key, src, out, onProgress: report);
      } finally {
        VaultCrypto.wipe(key);
      }
    };

_Job<void> _exportJob(Uint8List key, String path, String dest) => (report) {
      final r = BlobReader.open(key, path);
      try {
        r.decryptToFile(dest, onProgress: report);
      } finally {
        r.close();
        VaultCrypto.wipe(key);
      }
    };

_Job<(List<String>, List<String>, List<String>)> _verifyJob(
        Uint8List key, String root, List<(String, String)> entries) =>
    (report) {
      final missing = <String>[], corrupt = <String>[];
      var n = 0;
      for (final (id, rel) in entries) {
        final f = File(p.join(root, rel));
        if (!f.existsSync()) {
          missing.add(id);
        } else {
          try {
            final r = BlobReader.open(key, f.path);
            try {
              r.verify();
            } finally {
              r.close();
            }
          } catch (_) {
            corrupt.add(id);
          }
        }
        report(++n);
      }
      final known = entries.map((e) => p.join(root, e.$2)).toSet();
      final orphans = <String>[];
      final blobs = Directory(p.join(root, 'blobs'));
      if (blobs.existsSync()) {
        for (final e in blobs.listSync(recursive: true)) {
          if (e is File && e.path.endsWith('.pvb') && !known.contains(e.path)) {
            orphans.add(p.relative(e.path, from: root));
          }
        }
      }
      VaultCrypto.wipe(key);
      return (missing, corrupt, orphans);
    };

void Function(int) _bindTotal(ProgressCallback cb, int total) => (d) => cb(d, total);

T Function() _isolated<T>(_Job<T> work, int every, SendPort? sp) => () {
      var last = -every;
      return work((d) {
        if (sp != null && d - last >= every) {
          last = d;
          sp.send(d);
        }
      });
    };

/// Runs [work] in a fresh isolate, forwarding throttled progress reports.
Future<T> _runWithProgress<T>(
  _Job<T> work,
  void Function(int done)? onProgress, {
  int every = 1 << 20,
}) async {
  if (onProgress == null) return Isolate.run(_isolated(work, every, null));
  final rp = ReceivePort();
  final sub = rp.listen((m) => onProgress(m as int));
  try {
    return await Isolate.run(_isolated(work, every, rp.sendPort));
  } finally {
    await sub.cancel();
    rp.close();
  }
}

/// Overwrites a file with zeros before deleting it. On SSDs / copy-on-write
/// filesystems (APFS, Btrfs) this does NOT guarantee the old blocks are gone.
void overwriteAndDelete(String path) {
  final f = File(path);
  if (!f.existsSync()) return;
  final len = f.lengthSync();
  final raf = f.openSync(mode: FileMode.append);
  try {
    raf.setPositionSync(0);
    final zeros = Uint8List(1 << 16);
    var left = len;
    while (left > 0) {
      final n = left < zeros.length ? left : zeros.length;
      raf.writeFromSync(zeros, 0, n);
      left -= n;
    }
    raf.flushSync();
  } finally {
    raf.closeSync();
  }
  f.deleteSync();
}
