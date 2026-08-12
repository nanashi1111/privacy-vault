import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:pointycastle/export.dart' as pc;

import 'blob.dart';
import 'crypto.dart';
import 'errors.dart';
import 'vault.dart';

/// Reads a CalcSafe (mobile, format v1) vault folder copied to this computer —
/// the folder containing `settings.json`, `vault_db.json` and the `*.enc` files
/// (on Android: `/storage/emulated/0/.calcsafe_not_delete/.vault_data/`).
///
/// Key schemes (see calcsafe `lib/services/vault_key_core.dart`):
/// - kdfVersion 1 (legacy): passwordHash = b64(SHA256("verify:"+pin || salt)),
///   kek = SHA256(SHA256(pin || salt) || salt)
/// - kdfVersion 2: kek = Argon2id(pin, salt, kdfParams{m,t,p}), verified with
///   masterKeyCheck = HMAC-SHA256(masterKey, "calcsafe-key-check")
/// - both: masterKey = AES-256-CBC-PKCS7(kek).decrypt(iv16 || ct)
/// - each file = iv16 || AES-256-CBC-PKCS7(masterKey, plaintext)
class CalcSafeV1Source {
  CalcSafeV1Source._(this.dir, this.settings, this.db, this._encFiles);

  final String dir;
  final Map<String, dynamic> settings;
  final Map<String, dynamic> db;
  final Map<String, String> _encFiles; // basename → absolute path

  static CalcSafeV1Source open(String dirPath) {
    Map<String, dynamic> readJson(String name) {
      final f = File(p.join(dirPath, name));
      if (!f.existsSync()) {
        throw VaultNotFoundException('$name not found in $dirPath');
      }
      return (jsonDecode(f.readAsStringSync()) as Map).cast<String, dynamic>();
    }

    final settings = readJson('settings.json');
    final db = readJson('vault_db.json');
    final enc = <String, String>{};
    for (final e in Directory(dirPath).listSync(recursive: true)) {
      if (e is File && e.path.endsWith('.enc')) enc[p.basename(e.path)] = e.path;
    }
    return CalcSafeV1Source._(dirPath, settings, db, enc);
  }

  List<Map<String, dynamic>> get files => ((db['files'] as List?) ?? const [])
      .map((e) => (e as Map).cast<String, dynamic>())
      .toList();

  List<Map<String, dynamic>> get notes => ((db['notes'] as List?) ?? const [])
      .map((e) => (e as Map).cast<String, dynamic>())
      .toList();

  List<String> get customFolders =>
      ((db['customFolders'] as List?) ?? const []).cast<String>();

  String? encPathFor(Map<String, dynamic> file) =>
      _encFiles[p.basename((file['vaultPath'] as String).replaceAll('\\', '/'))];

  /// Returns the v1 master key or throws [WrongCredentialsException].
  Uint8List unlock(String pin) {
    final saltB64 = settings['masterKeySalt'] as String? ?? '';
    final encKeyB64 = settings['encryptedMasterKey'] as String? ?? '';
    if (saltB64.isEmpty || encKeyB64.isEmpty) {
      throw const VaultCorruptedException('settings.json has no master key');
    }
    final salt = base64Decode(saltB64);
    final version = settings['kdfVersion'] as int? ?? 1;
    if (version >= 2) return _unlockV2(pin, salt, base64Decode(encKeyB64));
    final storedHash = settings['passwordHash'] as String? ?? '';
    if (storedHash.isNotEmpty) {
      final h = VaultCrypto.sha256(
          Uint8List.fromList([...utf8.encode('verify:$pin'), ...salt]));
      if (!VaultCrypto.constantTimeEquals(base64Encode(h).codeUnits, storedHash.codeUnits)) {
        throw const WrongCredentialsException();
      }
    }
    final first = VaultCrypto.sha256(Uint8List.fromList([...utf8.encode(pin), ...salt]));
    final kek = VaultCrypto.sha256(Uint8List.fromList([...first, ...salt]));
    try {
      final key = cbcDecrypt(kek, base64Decode(encKeyB64));
      if (key.length != 32) throw const WrongCredentialsException();
      return key;
    } on VaultCorruptedException {
      throw const WrongCredentialsException();
    }
  }

  Uint8List _unlockV2(String pin, Uint8List salt, Uint8List wrapped) {
    final checkB64 = settings['masterKeyCheck'] as String? ?? '';
    if (checkB64.isEmpty) throw const VaultCorruptedException('missing masterKeyCheck');
    final kp = (settings['kdfParams'] as Map?)?.cast<String, dynamic>() ?? const {};
    final m = kp['m'] as int? ?? 32 * 1024, t = kp['t'] as int? ?? 3, p = kp['p'] as int? ?? 1;
    if (m < 8 || m > 4 * 1024 * 1024 || t < 1 || t > 64 || p < 1 || p > 16) {
      throw const VaultCorruptedException('kdf params out of range');
    }
    final kek = VaultCrypto.argon2id(utf8.encode(pin), salt,
        memoryKiB: m, iterations: t, parallelism: p);
    Uint8List key;
    try {
      key = cbcDecrypt(kek, wrapped);
    } on VaultCorruptedException {
      throw const WrongCredentialsException();
    } finally {
      VaultCrypto.wipe(kek);
    }
    final check = VaultCrypto.hmacSha256(key, utf8.encode('calcsafe-key-check'));
    if (key.length != 32 || !VaultCrypto.constantTimeEquals(check, base64Decode(checkB64))) {
      VaultCrypto.wipe(key);
      throw const WrongCredentialsException();
    }
    return key;
  }

  static Uint8List cbcDecrypt(Uint8List key, Uint8List data) {
    final src = CbcDecryptSource(BytesByteSource(data), key);
    final b = BytesBuilder();
    final buf = Uint8List(4096);
    while (true) {
      final n = src.readInto(buf);
      if (n == 0) break;
      b.add(Uint8List.sublistView(buf, 0, n));
    }
    return b.takeBytes();
  }
}

/// Streaming AES-256-CBC + PKCS7 decryption of `iv16 || ciphertext`.
class CbcDecryptSource implements ByteSource {
  CbcDecryptSource(this._inner, Uint8List key) {
    final iv = Uint8List(16);
    if (_fill(iv) != 16) throw const VaultCorruptedException('missing IV');
    _cipher = pc.CBCBlockCipher(pc.AESEngine())
      ..init(false, pc.ParametersWithIV(pc.KeyParameter(key), iv));
  }

  final ByteSource _inner;
  late final pc.CBCBlockCipher _cipher;
  final _out = BytesBuilder(copy: false);
  Uint8List _pending = Uint8List(0); // decrypted bytes not yet returned
  Uint8List? _heldBlock; // last decrypted block, may carry padding
  bool _eof = false;

  int _fill(Uint8List b) {
    var t = 0;
    while (t < b.length) {
      final tmp = Uint8List(b.length - t);
      final n = _inner.readInto(tmp);
      if (n == 0) break;
      b.setRange(t, t + n, tmp);
      t += n;
    }
    return t;
  }

  void _produce() {
    final inBuf = Uint8List(64 * 1024);
    final n = _fill(inBuf);
    if (n % 16 != 0) throw const VaultCorruptedException('CBC length not block aligned');
    if (n == 0) {
      _eof = true;
      final last = _heldBlock;
      if (last == null) throw const VaultCorruptedException('empty CBC payload');
      final pad = last[15];
      if (pad < 1 || pad > 16) throw const VaultCorruptedException('bad PKCS7 padding');
      for (var i = 16 - pad; i < 16; i++) {
        if (last[i] != pad) throw const VaultCorruptedException('bad PKCS7 padding');
      }
      _out.add(Uint8List.sublistView(last, 0, 16 - pad));
      _heldBlock = null;
      return;
    }
    if (_heldBlock != null) _out.add(_heldBlock!);
    final dec = Uint8List(n);
    for (var o = 0; o < n; o += 16) {
      _cipher.processBlock(inBuf, o, dec, o);
    }
    _out.add(Uint8List.sublistView(dec, 0, n - 16));
    _heldBlock = Uint8List.fromList(Uint8List.sublistView(dec, n - 16));
  }

  @override
  int readInto(Uint8List buffer) {
    var written = 0;
    while (written < buffer.length) {
      if (_pending.isEmpty) {
        if (_out.isEmpty) {
          if (_eof) break;
          _produce();
          continue;
        }
        _pending = _out.takeBytes();
        continue;
      }
      final n = (buffer.length - written).clamp(0, _pending.length);
      buffer.setRange(written, written + n, _pending);
      _pending = Uint8List.sublistView(_pending, n);
      written += n;
    }
    return written;
  }

  @override
  void close() => _inner.close();
}

class V1ImportReport {
  int imported = 0;
  int notes = 0;
  final List<String> missing = [];
  final List<String> failed = [];
}

/// Imports a CalcSafe v1 vault into an unlocked v2 [vault]. v1 folder paths
/// ("Pictures", "Pictures/Trip") become v2 folders under a top-level
/// "CalcSafe import" folder. Deleted v1 items land in the v2 trash.
Future<V1ImportReport> importCalcSafeV1(
  Vault vault,
  CalcSafeV1Source src,
  String pin, {
  ProgressCallback? onProgress,
}) async {
  final v1Key = src.unlock(pin);
  final report = V1ImportReport();
  try {
    final root = vault.createFolder('CalcSafe import');
    final folderIds = <String, String>{};
    String folderFor(String path) {
      final parts = path.split('/').where((s) => s.isNotEmpty).toList();
      var parent = root.id;
      var acc = '';
      for (final part in parts) {
        acc = acc.isEmpty ? part : '$acc/$part';
        parent = folderIds[acc] ??= vault.createFolder(part, parentId: parent).id;
      }
      return parent;
    }

    for (final f in src.customFolders) {
      folderFor(f);
    }

    final files = src.files;
    for (var i = 0; i < files.length; i++) {
      final f = files[i];
      final name = f['originalName'] as String? ?? 'file';
      final encPath = src.encPathFor(f);
      if (encPath == null) {
        report.missing.add(name);
        continue;
      }
      final key = Uint8List.fromList(v1Key);
      final deleted = f['isDeleted'] as bool? ?? false;
      try {
        await vault.importFromSource(
          _v1SourceFactory(encPath, key),
          name: name,
          folderId: folderFor(f['folder'] as String? ?? 'Files'),
          addedAt: DateTime.tryParse(f['addedAt'] as String? ?? ''),
          deletedAt: deleted
              ? DateTime.tryParse(f['deletedAt'] as String? ?? '') ?? DateTime.now()
              : null,
        );
        report.imported++;
      } catch (_) {
        report.failed.add(name);
      } finally {
        VaultCrypto.wipe(key);
      }
      onProgress?.call(i + 1, files.length);
    }

    for (final n in src.notes) {
      final note = vault.createNote(
          title: n['title'] as String? ?? '',
          content: n['content'] as String? ?? '');
      if (n['isDeleted'] == true) vault.trashNote(note);
      report.notes++;
    }
    vault.save();
    return report;
  } finally {
    VaultCrypto.wipe(v1Key);
  }
}

// Top-level so the closure's context holds only sendable values.
ByteSource Function() _v1SourceFactory(String encPath, Uint8List key) =>
    () => CbcDecryptSource(FileByteSource(encPath), key);
