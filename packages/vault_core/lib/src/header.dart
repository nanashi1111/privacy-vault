import 'dart:convert';
import 'dart:typed_data';

import 'crypto.dart';
import 'errors.dart';

/// Argon2id cost parameters.
class KdfParams {
  const KdfParams({
    required this.memoryKiB,
    required this.iterations,
    required this.parallelism,
  });

  /// Interactive password unlock (~0.3–0.6 s on a modern desktop, pure Dart).
  static const password =
      KdfParams(memoryKiB: 64 * 1024, iterations: 3, parallelism: 1);

  /// Recovery codes carry 160 bits of entropy, so a lighter cost is fine.
  static const recovery =
      KdfParams(memoryKiB: 16 * 1024, iterations: 2, parallelism: 1);

  /// Numeric PINs (4–8 digits) have very little entropy, so each guess is
  /// made as expensive as interactive use allows (~0.5 s, 128 MiB).
  static const pin =
      KdfParams(memoryKiB: 128 * 1024, iterations: 3, parallelism: 1);

  /// Fast parameters for tests only.
  static const testing = KdfParams(memoryKiB: 256, iterations: 1, parallelism: 1);

  final int memoryKiB;
  final int iterations;
  final int parallelism;

  Map<String, dynamic> toJson() => {
        'alg': 'argon2id',
        'm': memoryKiB,
        't': iterations,
        'p': parallelism,
      };

  factory KdfParams.fromJson(Map<String, dynamic> j) {
    if (j['alg'] != 'argon2id') {
      throw VaultCorruptedException('unknown kdf ${j['alg']}');
    }
    final m = j['m'] as int, t = j['t'] as int, p = j['p'] as int;
    // Guard against a tampered header requesting absurd resources.
    if (m < 8 || m > 4 * 1024 * 1024 || t < 1 || t > 64 || p < 1 || p > 16) {
      throw const VaultCorruptedException('kdf params out of range');
    }
    return KdfParams(memoryKiB: m, iterations: t, parallelism: p);
  }
}

enum SlotType { password, recovery, device, pin }

/// One way of unwrapping the master key. The vault has no password hash: a
/// slot is verified by the AEAD tag on the wrapped key, with the vault id
/// bound in as associated data so slots can't be swapped between vaults.
class KeySlot {
  KeySlot({
    required this.id,
    required this.type,
    required this.kdf,
    required this.salt,
    required this.nonce,
    required this.wrappedKey,
  });

  final String id;
  final SlotType type;
  final KdfParams? kdf; // null for device slots (raw 32-byte KEK)
  final Uint8List salt;
  final Uint8List nonce;
  final Uint8List wrappedKey;

  static Uint8List _aad(String vaultId, SlotType type) =>
      utf8.encode('pv/slot/v1|$vaultId|${type.name}');

  /// Derives the KEK for a secret (password or recovery code). Slow.
  static Uint8List deriveKek(String secret, Uint8List salt, KdfParams kdf) =>
      VaultCrypto.argon2id(utf8.encode(secret), salt,
          memoryKiB: kdf.memoryKiB,
          iterations: kdf.iterations,
          parallelism: kdf.parallelism);

  factory KeySlot.wrap({
    required String vaultId,
    required SlotType type,
    required Uint8List masterKey,
    required Uint8List kek,
    KdfParams? kdf,
    Uint8List? salt,
  }) {
    final nonce = VaultCrypto.randomBytes(VaultCrypto.nonceLength);
    return KeySlot(
      id: _hex(VaultCrypto.randomBytes(6)),
      type: type,
      kdf: kdf,
      salt: salt ?? Uint8List(0),
      nonce: nonce,
      wrappedKey:
          VaultCrypto.seal(kek, nonce, masterKey, _aad(vaultId, type)),
    );
  }

  /// Returns the master key, or throws [VaultCorruptedException] if the KEK
  /// is wrong (indistinguishable from tampering by design).
  Uint8List unwrap(String vaultId, Uint8List kek) =>
      VaultCrypto.open(kek, nonce, wrappedKey, _aad(vaultId, type));

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        if (kdf != null) 'kdf': kdf!.toJson(),
        'salt': base64Encode(salt),
        'nonce': base64Encode(nonce),
        'wrapped': base64Encode(wrappedKey),
      };

  factory KeySlot.fromJson(Map<String, dynamic> j) => KeySlot(
        id: j['id'] as String,
        type: SlotType.values.byName(j['type'] as String),
        kdf: j['kdf'] == null
            ? null
            : KdfParams.fromJson((j['kdf'] as Map).cast<String, dynamic>()),
        salt: base64Decode(j['salt'] as String),
        nonce: base64Decode(j['nonce'] as String),
        wrappedKey: base64Decode(j['wrapped'] as String),
      );
}

/// `vault.json` — the only plaintext file in a vault. Contains no user data:
/// format version, random vault id, and key slots.
class VaultHeader {
  VaultHeader({
    required this.version,
    required this.vaultId,
    required this.createdAt,
    required this.slots,
  });

  static const currentVersion = 2;
  static const fileName = 'vault.json';

  final int version;
  final String vaultId;
  final DateTime createdAt;
  final List<KeySlot> slots;

  Map<String, dynamic> toJson() => {
        'format': 'privacy-vault',
        'version': version,
        'vaultId': vaultId,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'slots': slots.map((s) => s.toJson()).toList(),
      };

  factory VaultHeader.fromJson(Map<String, dynamic> j) {
    if (j['format'] != 'privacy-vault') {
      throw const VaultNotFoundException('not a Privacy Vault header');
    }
    final v = j['version'] as int;
    if (v != currentVersion) throw UnsupportedVaultVersionException(v);
    return VaultHeader(
      version: v,
      vaultId: j['vaultId'] as String,
      createdAt: DateTime.parse(j['createdAt'] as String),
      slots: (j['slots'] as List)
          .map((e) => KeySlot.fromJson((e as Map).cast<String, dynamic>()))
          .toList(),
    );
  }

  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());
}

String _hex(Uint8List b) =>
    b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

String randomId() {
  // RFC 4122 v4 UUID from a CSPRNG.
  final b = VaultCrypto.randomBytes(16);
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = _hex(b);
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}
