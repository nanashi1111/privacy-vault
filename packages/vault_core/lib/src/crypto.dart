import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart' as pc;

import 'errors.dart';

/// Low-level primitives. Everything here is synchronous and free of global
/// state so it can run inside `Isolate.run`.
///
/// - KDF: Argon2id (RFC 9106)
/// - AEAD: ChaCha20-Poly1305 (RFC 8439), 32-byte key, 12-byte nonce, 16-byte tag
/// - KDF for sub-keys: HKDF-SHA256 (RFC 5869)
abstract final class VaultCrypto {
  static const keyLength = 32;
  static const nonceLength = 12;
  static const tagLength = 16;

  static final Random _rng = Random.secure();

  static Uint8List randomBytes(int length) {
    final out = Uint8List(length);
    for (var i = 0; i < length; i++) {
      out[i] = _rng.nextInt(256);
    }
    return out;
  }

  /// Argon2id(secret, salt) → 32-byte key.
  static Uint8List argon2id(
    Uint8List secret,
    Uint8List salt, {
    required int memoryKiB,
    required int iterations,
    required int parallelism,
    int length = keyLength,
  }) {
    final gen = pc.Argon2BytesGenerator()
      ..init(pc.Argon2Parameters(
        pc.Argon2Parameters.ARGON2_id,
        salt,
        desiredKeyLength: length,
        iterations: iterations,
        memory: memoryKiB,
        lanes: parallelism,
        version: pc.Argon2Parameters.ARGON2_VERSION_13,
      ));
    final out = Uint8List(length);
    gen.deriveKey(secret, 0, out, 0);
    return out;
  }

  /// HKDF-SHA256.
  static Uint8List hkdf(
    Uint8List ikm, {
    required Uint8List salt,
    required String info,
    int length = keyLength,
  }) {
    final d = pc.HKDFKeyDerivator(pc.SHA256Digest())
      ..init(pc.HkdfParameters(ikm, length, salt, utf8.encode(info)));
    final out = Uint8List(length);
    d.deriveKey(null, 0, out, 0);
    return out;
  }

  static Uint8List hmacSha256(Uint8List key, Uint8List data) {
    final h = pc.HMac(pc.SHA256Digest(), 64)..init(pc.KeyParameter(key));
    return h.process(data);
  }

  static Uint8List sha256(Uint8List data) => pc.SHA256Digest().process(data);

  static pc.ChaCha20Poly1305 _aead(
      bool encrypt, Uint8List key, Uint8List nonce, Uint8List aad) {
    if (key.length != keyLength) throw ArgumentError('key must be 32 bytes');
    if (nonce.length != nonceLength) {
      throw ArgumentError('nonce must be 12 bytes');
    }
    return pc.ChaCha20Poly1305(pc.ChaCha7539Engine(), pc.Poly1305())
      ..init(encrypt,
          pc.AEADParameters(pc.KeyParameter(key), tagLength * 8, nonce, aad));
  }

  /// Returns ciphertext || tag.
  static Uint8List seal(Uint8List key, Uint8List nonce, Uint8List plaintext,
      [Uint8List? aad]) {
    final c = _aead(true, key, nonce, aad ?? Uint8List(0));
    final out = Uint8List(plaintext.length + tagLength);
    var len = c.processBytes(plaintext, 0, plaintext.length, out, 0);
    len += c.doFinal(out, len);
    return len == out.length ? out : Uint8List.sublistView(out, 0, len);
  }

  /// Opens ciphertext || tag. Throws [VaultCorruptedException] on tag failure.
  static Uint8List open(Uint8List key, Uint8List nonce, Uint8List sealed,
      [Uint8List? aad]) {
    if (sealed.length < tagLength) {
      throw const VaultCorruptedException('ciphertext shorter than tag');
    }
    final c = _aead(false, key, nonce, aad ?? Uint8List(0));
    final out = Uint8List(sealed.length - tagLength);
    try {
      var len = c.processBytes(sealed, 0, sealed.length, out, 0);
      len += c.doFinal(out, len);
      return len == out.length ? out : Uint8List.sublistView(out, 0, len);
    } on pc.InvalidCipherTextException {
      wipe(out);
      throw const VaultCorruptedException('authentication failed');
    } on ArgumentError {
      wipe(out);
      throw const VaultCorruptedException('authentication failed');
    }
  }

  /// Constant-time comparison.
  static bool constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  /// Best-effort zeroization (Dart GC may still hold copies).
  static void wipe(Uint8List? bytes) {
    if (bytes == null) return;
    bytes.fillRange(0, bytes.length, 0);
  }
}
