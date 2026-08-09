import 'dart:io';
import 'dart:typed_data';

import 'crypto.dart';
import 'errors.dart';

/// Sequential plaintext source for [BlobCodec.encryptSource].
abstract class ByteSource {
  /// Fill [buffer] from the start; return number of bytes read (0 = EOF).
  int readInto(Uint8List buffer);
  void close();
}

class FileByteSource implements ByteSource {
  FileByteSource(String path) : _raf = File(path).openSync();
  final RandomAccessFile _raf;
  @override
  int readInto(Uint8List buffer) {
    var total = 0;
    while (total < buffer.length) {
      final n = _raf.readIntoSync(buffer, total);
      if (n == 0) break;
      total += n;
    }
    return total;
  }

  @override
  void close() => _raf.closeSync();
}

class BytesByteSource implements ByteSource {
  BytesByteSource(this._data);
  final Uint8List _data;
  int _pos = 0;
  @override
  int readInto(Uint8List buffer) {
    final n = (_data.length - _pos).clamp(0, buffer.length);
    buffer.setRange(0, n, _data, _pos);
    _pos += n;
    return n;
  }

  @override
  void close() {}
}

/// Privacy Vault blob format v1 ("PVB2" magic = vault format 2).
///
/// ```
/// header (32 B): "PVB2" | u8 blobVersion=1 | u8 log2(chunkSize) | u16 0 | 24 B fileSalt
/// chunk[i]     : ChaCha20-Poly1305(fileKey, nonce_i, plaintext_i, aad=header)
/// fileKey      = HKDF-SHA256(masterKey, salt=fileSalt, info="pv/blob/v1")
/// nonce_i      = u64be(i) | u8 isFinal | 0x000000
/// ```
///
/// Every chunk except the last holds exactly `chunkSize` plaintext bytes; the
/// last chunk (flagged final, possibly empty) holds 0..chunkSize bytes. The
/// final flag in the nonce detects truncation and the index detects
/// reordering. Fixed chunk sizes make random access O(1) (video seeking).
abstract final class BlobCodec {
  static const magic = [0x50, 0x56, 0x42, 0x32]; // PVB2
  static const blobVersion = 1;
  static const headerLength = 32;
  static const defaultChunkLog = 16; // 64 KiB
  static const _info = 'pv/blob/v1';

  static Uint8List _makeHeader(int chunkLog, Uint8List fileSalt) {
    final h = Uint8List(headerLength);
    h.setRange(0, 4, magic);
    h[4] = blobVersion;
    h[5] = chunkLog;
    h.setRange(8, 32, fileSalt);
    return h;
  }

  static Uint8List _nonce(int index, bool last) {
    final n = Uint8List(12);
    final bd = ByteData.sublistView(n);
    bd.setUint32(0, index ~/ 0x100000000);
    bd.setUint32(4, index % 0x100000000);
    n[8] = last ? 1 : 0;
    return n;
  }

  static Uint8List _fileKey(Uint8List masterKey, Uint8List header) =>
      VaultCrypto.hkdf(masterKey,
          salt: Uint8List.sublistView(header, 8, 32), info: _info);

  /// Streams [source] into [sink] as an encrypted blob. Returns plaintext size.
  static int encryptSource(
    Uint8List masterKey,
    ByteSource source,
    void Function(Uint8List bytes) sink, {
    int chunkLog = defaultChunkLog,
    void Function(int plainBytesDone)? onProgress,
  }) {
    final chunkSize = 1 << chunkLog;
    final header = _makeHeader(chunkLog, VaultCrypto.randomBytes(24));
    final key = _fileKey(masterKey, header);
    try {
      sink(header);
      var cur = Uint8List(chunkSize);
      var curLen = source.readInto(cur);
      var next = Uint8List(chunkSize);
      var index = 0;
      var total = 0;
      while (true) {
        // Look ahead one chunk to know whether `cur` is the final one.
        final nextLen = curLen == chunkSize ? source.readInto(next) : 0;
        final last = nextLen == 0;
        sink(VaultCrypto.seal(key, _nonce(index, last),
            Uint8List.sublistView(cur, 0, curLen), header));
        total += curLen;
        onProgress?.call(total);
        if (last) break;
        index++;
        final t = cur;
        cur = next;
        next = t;
        curLen = nextLen;
      }
      VaultCrypto.wipe(cur);
      VaultCrypto.wipe(next);
      return total;
    } finally {
      VaultCrypto.wipe(key);
    }
  }

  /// Encrypt a file to [outPath]. Writes to `<outPath>.part` then renames, so
  /// an interrupted import never leaves a half-written blob in place.
  static int encryptFile(
    Uint8List masterKey,
    String inPath,
    String outPath, {
    void Function(int plainBytesDone)? onProgress,
  }) {
    final src = FileByteSource(inPath);
    try {
      return encryptSourceToFile(masterKey, src, outPath,
          onProgress: onProgress);
    } finally {
      src.close();
    }
  }

  static int encryptSourceToFile(
    Uint8List masterKey,
    ByteSource src,
    String outPath, {
    void Function(int plainBytesDone)? onProgress,
  }) {
    final part = File('$outPath.part');
    part.parent.createSync(recursive: true);
    final raf = part.openSync(mode: FileMode.writeOnly);
    try {
      final n = encryptSource(masterKey, src, raf.writeFromSync,
          onProgress: onProgress);
      raf.flushSync();
      raf.closeSync();
      part.renameSync(outPath);
      return n;
    } catch (_) {
      try {
        raf.closeSync();
      } catch (_) {}
      if (part.existsSync()) part.deleteSync();
      rethrow;
    }
  }

  static Uint8List encryptBytes(Uint8List masterKey, Uint8List data) {
    final b = BytesBuilder(copy: false);
    encryptSource(masterKey, BytesByteSource(data), b.add);
    return b.takeBytes();
  }

  static Uint8List decryptBytes(Uint8List masterKey, Uint8List blob) {
    final r = BlobReader._fromBytes(masterKey, blob);
    try {
      return r.readAll();
    } finally {
      r.close();
    }
  }
}

/// Random-access reader for a blob, from a file or memory.
class BlobReader {
  BlobReader._(this._key, this._header, this._readAt, this._totalLen,
      this._closer) {
    final chunkLog = _header[5];
    if (chunkLog < 10 || chunkLog > 24) {
      throw const VaultCorruptedException('bad chunk size');
    }
    chunkSize = 1 << chunkLog;
    final body = _totalLen - BlobCodec.headerLength;
    final stride = chunkSize + VaultCrypto.tagLength;
    chunkCount = body <= 0 ? 0 : (body + stride - 1) ~/ stride;
    if (chunkCount == 0) {
      throw const VaultCorruptedException('blob has no chunks');
    }
    final lastSealed = body - (chunkCount - 1) * stride;
    if (lastSealed < VaultCrypto.tagLength) {
      throw const VaultCorruptedException('truncated final chunk');
    }
    length = (chunkCount - 1) * chunkSize + lastSealed - VaultCrypto.tagLength;
  }

  /// Opens a blob file. Header is validated eagerly; chunk tags lazily.
  factory BlobReader.open(Uint8List masterKey, String path) {
    final raf = File(path).openSync();
    try {
      final total = raf.lengthSync();
      final header = _readHeader((o, n) {
        raf.setPositionSync(o);
        return raf.readSync(n);
      }, total);
      return BlobReader._(
        BlobCodec._fileKey(masterKey, header),
        header,
        (o, n) {
          raf.setPositionSync(o);
          return raf.readSync(n);
        },
        total,
        raf.closeSync,
      );
    } catch (_) {
      raf.closeSync();
      rethrow;
    }
  }

  factory BlobReader._fromBytes(Uint8List masterKey, Uint8List blob) {
    Uint8List at(int o, int n) =>
        Uint8List.sublistView(blob, o, (o + n).clamp(0, blob.length));
    final header = _readHeader(at, blob.length);
    return BlobReader._(
        BlobCodec._fileKey(masterKey, header), header, at, blob.length, () {});
  }

  static Uint8List _readHeader(
      Uint8List Function(int, int) readAt, int total) {
    if (total < BlobCodec.headerLength) {
      throw const VaultCorruptedException('blob too short');
    }
    final h = Uint8List.fromList(readAt(0, BlobCodec.headerLength));
    for (var i = 0; i < 4; i++) {
      if (h[i] != BlobCodec.magic[i]) {
        throw const VaultCorruptedException('bad blob magic');
      }
    }
    if (h[4] != BlobCodec.blobVersion) {
      throw UnsupportedVaultVersionException(h[4]);
    }
    return h;
  }

  final Uint8List _key;
  final Uint8List _header;
  final Uint8List Function(int offset, int length) _readAt;
  final int _totalLen;
  final void Function() _closer;
  late final int chunkSize;
  late final int chunkCount;

  /// Plaintext length.
  late final int length;

  int? _cachedIndex;
  Uint8List? _cachedChunk;
  bool _closed = false;

  Uint8List readChunk(int index) {
    if (_closed) throw StateError('reader closed');
    if (index < 0 || index >= chunkCount) throw RangeError.index(index, this);
    if (_cachedIndex == index) return _cachedChunk!;
    final stride = chunkSize + VaultCrypto.tagLength;
    final offset = BlobCodec.headerLength + index * stride;
    final want = (_totalLen - offset).clamp(0, stride);
    final sealed = _readAt(offset, want);
    if (sealed.length != want) {
      throw const VaultCorruptedException('short read');
    }
    final last = index == chunkCount - 1;
    final plain = VaultCrypto.open(
        _key, BlobCodec._nonce(index, last), sealed, _header);
    if (!last && plain.length != chunkSize) {
      throw const VaultCorruptedException('bad chunk length');
    }
    _cachedIndex = index;
    _cachedChunk = plain;
    return plain;
  }

  /// Reads plaintext bytes [start, start+count).
  Uint8List readRange(int start, int count) {
    if (start < 0 || start > length) throw RangeError.value(start);
    final end = (start + count).clamp(start, length);
    final out = Uint8List(end - start);
    var pos = start;
    while (pos < end) {
      final ci = pos ~/ chunkSize;
      final chunk = readChunk(ci);
      final inChunk = pos - ci * chunkSize;
      final n = (chunk.length - inChunk).clamp(0, end - pos);
      out.setRange(pos - start, pos - start + n, chunk, inChunk);
      pos += n;
    }
    return out;
  }

  Uint8List readAll() {
    final out = Uint8List(length);
    for (var i = 0; i < chunkCount; i++) {
      final c = readChunk(i);
      out.setRange(i * chunkSize, i * chunkSize + c.length, c);
    }
    return out;
  }

  /// Decrypts every chunk to [outPath] (written via `.part` + rename).
  void decryptToFile(String outPath, {void Function(int done)? onProgress}) {
    final part = File('$outPath.part');
    final raf = part.openSync(mode: FileMode.writeOnly);
    try {
      var done = 0;
      for (var i = 0; i < chunkCount; i++) {
        final c = readChunk(i);
        raf.writeFromSync(c);
        done += c.length;
        onProgress?.call(done);
      }
      raf.flushSync();
      raf.closeSync();
      part.renameSync(outPath);
    } catch (_) {
      try {
        raf.closeSync();
      } catch (_) {}
      if (part.existsSync()) part.deleteSync();
      rethrow;
    }
  }

  /// Verifies every chunk's tag without returning data.
  void verify() {
    for (var i = 0; i < chunkCount; i++) {
      readChunk(i);
    }
  }

  void close() {
    if (_closed) return;
    _closed = true;
    VaultCrypto.wipe(_key);
    VaultCrypto.wipe(_cachedChunk);
    _closer();
  }
}
