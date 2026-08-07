import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:pointycastle/export.dart' as pc;

import 'errors.dart';
import 'header.dart';
import 'vault.dart';

/// Single-file vault backup (`.pvbackup`).
///
/// Everything inside is already ciphertext (header has only wrapped keys), so
/// the container itself is not re-encrypted; it adds a SHA-256 trailer so a
/// damaged backup is detected *before* anything is restored.
///
/// ```
/// "PVBK" u8 version=1
/// repeat: u16 pathLen | utf8 path | u64 size | bytes
/// u16 0                                   (end marker)
/// 32 B SHA-256 of all preceding bytes
/// ```
abstract final class VaultBackup {
  static const _magic = [0x50, 0x56, 0x42, 0x4B];
  static const extension = 'pvbackup';

  static bool _include(String rel) {
    final base = p.basename(rel);
    if (base == Vault.lockFileName) return false;
    if (base.endsWith('.tmp') || base.endsWith('.part') || base.endsWith('.bak')) {
      return false;
    }
    if (base == '.DS_Store') return false;
    return rel == VaultHeader.fileName ||
        rel == Vault.indexFileName ||
        rel.startsWith('blobs/') ||
        rel.startsWith('thumbs/');
  }

  /// Writes a backup of the vault directory. Call `vault.save()` first so the
  /// index on disk is current. Returns the number of files written.
  static Future<int> create(String vaultDir, String destPath,
      {ProgressCallback? onProgress}) async {
    final files = <String>[];
    var total = 0;
    for (final e in Directory(vaultDir).listSync(recursive: true)) {
      if (e is! File) continue;
      final rel = p.relative(e.path, from: vaultDir).replaceAll('\\', '/');
      if (_include(rel)) {
        files.add(rel);
        total += e.lengthSync();
      }
    }
    files.sort();
    final rp = ReceivePort();
    final sp = rp.sendPort;
    final sub = rp.listen((m) => onProgress?.call(m as int, total));
    try {
      await Isolate.run(() {
        final part = File('$destPath.part');
        final raf = part.openSync(mode: FileMode.writeOnly);
        final digest = pc.SHA256Digest();
        void w(Uint8List b) {
          digest.update(b, 0, b.length);
          raf.writeFromSync(b);
        }

        try {
          w(Uint8List.fromList([..._magic, 1]));
          var done = 0, lastReport = 0;
          final buf = Uint8List(1 << 20);
          for (final rel in files) {
            final f = File(p.join(vaultDir, rel));
            final pathBytes = utf8.encode(rel);
            final size = f.lengthSync();
            final head = ByteData(2 + pathBytes.length + 8);
            head.setUint16(0, pathBytes.length);
            head.buffer.asUint8List().setRange(2, 2 + pathBytes.length, pathBytes);
            head.setUint64(2 + pathBytes.length, size);
            w(head.buffer.asUint8List());
            final src = f.openSync();
            try {
              var left = size;
              while (left > 0) {
                final n = src.readIntoSync(buf, 0, left < buf.length ? left : buf.length);
                if (n == 0) throw const VaultCorruptedException('file shrank during backup');
                w(Uint8List.sublistView(buf, 0, n));
                left -= n;
                done += n;
                if (done - lastReport > (1 << 22)) {
                  lastReport = done;
                  sp.send(done);
                }
              }
            } finally {
              src.closeSync();
            }
          }
          w(Uint8List(2)); // end marker
          final out = Uint8List(32);
          digest.doFinal(out, 0);
          raf.writeFromSync(out);
          raf.flushSync();
          raf.closeSync();
          part.renameSync(destPath);
          sp.send(done);
        } catch (_) {
          try {
            raf.closeSync();
          } catch (_) {}
          if (part.existsSync()) part.deleteSync();
          rethrow;
        }
      });
    } finally {
      await sub.cancel();
      rp.close();
    }
    return files.length;
  }

  /// Verifies the checksum, then extracts into [destDir] (must be empty or
  /// absent). Unlock the restored vault and run `verify()` afterwards.
  static Future<void> restore(String backupPath, String destDir,
      {ProgressCallback? onProgress}) async {
    final d = Directory(destDir);
    if (d.existsSync() && d.listSync().any((e) => !p.basename(e.path).startsWith('.'))) {
      throw VaultNotFoundException('Destination is not empty: $destDir');
    }
    final total = File(backupPath).lengthSync();
    final rp = ReceivePort();
    final sp = rp.sendPort;
    final sub = rp.listen((m) => onProgress?.call(m as int, total));
    try {
      await Isolate.run(() {
        final raf = File(backupPath).openSync();
        try {
          final len = raf.lengthSync();
          if (len < 5 + 2 + 32) throw const VaultCorruptedException('backup too short');
          // Pass 1: checksum.
          final digest = pc.SHA256Digest();
          final buf = Uint8List(1 << 20);
          var left = len - 32;
          while (left > 0) {
            final n = raf.readIntoSync(buf, 0, left < buf.length ? left : buf.length);
            digest.update(buf, 0, n);
            left -= n;
          }
          final want = Uint8List(32);
          digest.doFinal(want, 0);
          final got = raf.readSync(32);
          for (var i = 0; i < 32; i++) {
            if (want[i] != got[i]) {
              throw const VaultCorruptedException('backup checksum mismatch');
            }
          }
          // Pass 2: extract.
          raf.setPositionSync(0);
          final head = raf.readSync(5);
          for (var i = 0; i < 4; i++) {
            if (head[i] != _magic[i]) throw const VaultCorruptedException('not a backup file');
          }
          if (head[4] != 1) throw UnsupportedVaultVersionException(head[4]);
          Directory(destDir).createSync(recursive: true);
          final root = p.canonicalize(destDir);
          var done = 0;
          while (true) {
            final pl = ByteData.sublistView(raf.readSync(2)).getUint16(0);
            if (pl == 0) break;
            final rel = utf8.decode(raf.readSync(pl));
            final size = ByteData.sublistView(raf.readSync(8)).getUint64(0);
            final target = p.canonicalize(p.join(destDir, rel));
            if (p.isAbsolute(rel) || !p.isWithin(root, target)) {
              throw VaultCorruptedException('unsafe path in backup: $rel');
            }
            File(target).parent.createSync(recursive: true);
            final out = File(target).openSync(mode: FileMode.writeOnly);
            try {
              var rem = size;
              while (rem > 0) {
                final n = raf.readIntoSync(buf, 0, rem < buf.length ? rem : buf.length);
                if (n == 0) throw const VaultCorruptedException('truncated entry');
                out.writeFromSync(buf, 0, n);
                rem -= n;
                done += n;
              }
            } finally {
              out.closeSync();
            }
            sp.send(done);
          }
          if (!File(p.join(destDir, VaultHeader.fileName)).existsSync()) {
            throw const VaultCorruptedException('backup has no vault header');
          }
        } finally {
          raf.closeSync();
        }
      });
    } finally {
      await sub.cancel();
      rp.close();
    }
  }
}
