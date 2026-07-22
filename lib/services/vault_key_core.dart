// Pure-Dart key management primitives for the vault.
//
// Nothing in this file touches Flutter, the filesystem or SettingsService, so
// it can be unit-tested directly. [CryptoService] wires it to the real
// settings store.

import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:pointycastle/export.dart' as pc;

// ═════════════════════════════════════════════════════════════════════════
// KDF
// ═════════════════════════════════════════════════════════════════════════

/// Current key-derivation scheme version stored in `kdfVersion`.
///
/// * 1 (or missing): legacy SHA256(SHA256(pin+salt)+salt) wrap key plus a
///   separate `passwordHash` verifier. Only ever read, never written.
/// * 2: Argon2id wrap key, verified via `masterKeyCheck` (HMAC of the master
///   key). Optional recovery slot wrapped under Argon2id(answer).
const int kCurrentKdfVersion = 2;

/// Argon2id cost parameters. Persisted next to every slot so they can be
/// tuned later without breaking existing vaults.
class KdfParams {
  /// Memory cost in KiB.
  final int memoryKiB;
  final int iterations;
  final int parallelism;

  const KdfParams({
    required this.memoryKiB,
    required this.iterations,
    required this.parallelism,
  });

  /// Phone-friendly defaults: 32 MiB, t=3, p=1.
  static const KdfParams defaults =
      KdfParams(memoryKiB: 32 * 1024, iterations: 3, parallelism: 1);

  Map<String, dynamic> toJson() =>
      {'m': memoryKiB, 't': iterations, 'p': parallelism};

  static KdfParams? fromJson(Object? json) {
    if (json is! Map) return null;
    final m = json['m'], t = json['t'], p = json['p'];
    if (m is! int || t is! int || p is! int) return null;
    if (m < 8 || t < 1 || p < 1) return null;
    return KdfParams(memoryKiB: m, iterations: t, parallelism: p);
  }

  @override
  bool operator ==(Object other) =>
      other is KdfParams &&
      other.memoryKiB == memoryKiB &&
      other.iterations == iterations &&
      other.parallelism == parallelism;

  @override
  int get hashCode => Object.hash(memoryKiB, iterations, parallelism);
}

/// Synchronous Argon2id derivation of a 32-byte key. Heavy — never call this
/// on the UI isolate; use [deriveArgon2idAsync].
Uint8List deriveArgon2id(String secret, Uint8List salt, KdfParams params) {
  final p = pc.Argon2Parameters(
    pc.Argon2Parameters.ARGON2_id,
    Uint8List.fromList(salt),
    desiredKeyLength: 32,
    iterations: params.iterations,
    memory: params.memoryKiB,
    lanes: params.parallelism,
    version: pc.Argon2Parameters.ARGON2_VERSION_13,
  );
  final gen = pc.Argon2BytesGenerator()..init(p);
  final out = Uint8List(32);
  final input = Uint8List.fromList(utf8.encode(secret));
  gen.deriveKey(input, 0, out, 0);
  return out;
}

/// Signature of a KDF runner — injectable so tests can use cheap params.
typedef KdfRunner = Future<Uint8List> Function(
    String secret, Uint8List salt, KdfParams params);

/// Runs [deriveArgon2id] on a background isolate.
Future<Uint8List> deriveArgon2idAsync(
    String secret, Uint8List salt, KdfParams params) {
  final saltCopy = Uint8List.fromList(salt);
  return Isolate.run(() => deriveArgon2id(secret, saltCopy, params));
}

// ── Legacy (kdfVersion 1) ────────────────────────────────────────────────

/// Legacy wrap-key derivation: SHA256(SHA256(utf8(pin)+salt)+salt).
Uint8List legacyDeriveKey(String password, Uint8List salt) {
  final first = sha256.convert([...utf8.encode(password), ...salt]);
  final second = sha256.convert([...first.bytes, ...salt]);
  return Uint8List.fromList(second.bytes);
}

/// Legacy verifier: b64(SHA256(utf8('verify:'+pin)+salt)).
String legacyHashPassword(String password, Uint8List salt) {
  final hash = sha256.convert([...utf8.encode('verify:$password'), ...salt]);
  return base64Encode(hash.bytes);
}

/// Searches all 1–8 digit PINs for one matching a legacy `passwordHash`.
///
/// Only used for the one-off recovery of a pre-Argon2 vault whose owner
/// forgot the PIN before ever unlocking with the new version (so no recovery
/// slot exists yet). The legacy verifier makes this feasible; without it the
/// only alternative would be discarding the master key and all data.
String? legacyFindPin(Uint8List salt, String passwordHash) {
  final target = base64Decode(passwordHash);
  final prefix = utf8.encode('verify:');
  for (var len = 1; len <= 8; len++) {
    final buf = Uint8List(prefix.length + len + salt.length)
      ..setRange(0, prefix.length, prefix)
      ..setRange(prefix.length + len, prefix.length + len + salt.length, salt);
    final limit = pow(10, len).toInt();
    for (var n = 0; n < limit; n++) {
      var v = n;
      for (var i = prefix.length + len - 1; i >= prefix.length; i--) {
        buf[i] = 0x30 + (v % 10);
        v ~/= 10;
      }
      final digest = sha256.convert(buf).bytes;
      if (constantTimeEquals(digest, target)) {
        return String.fromCharCodes(buf, prefix.length, prefix.length + len);
      }
    }
  }
  return null;
}

// ═════════════════════════════════════════════════════════════════════════
// Symmetric helpers
// ═════════════════════════════════════════════════════════════════════════

/// AES-256-CBC + PKCS7. Output = [16-byte IV] + ciphertext. Byte-compatible
/// with the format the app has always used for the wrapped master key.
Uint8List aesCbcEncrypt(Uint8List data, Uint8List key, {Uint8List? iv}) {
  final ivBytes = iv ?? secureRandomBytes(16);
  final cipher = pc.PaddedBlockCipherImpl(
      pc.PKCS7Padding(), pc.CBCBlockCipher(pc.AESEngine()))
    ..init(
        true,
        pc.PaddedBlockCipherParameters(
            pc.ParametersWithIV(pc.KeyParameter(key), ivBytes), null));
  final ct = cipher.process(data);
  return Uint8List(16 + ct.length)
    ..setRange(0, 16, ivBytes)
    ..setRange(16, 16 + ct.length, ct);
}

/// Inverse of [aesCbcEncrypt]. Throws on malformed input / bad padding.
Uint8List aesCbcDecrypt(Uint8List data, Uint8List key) {
  if (data.length < 32 || data.length % 16 != 0) {
    throw const FormatException('Ciphertext has invalid length');
  }
  final cipher = pc.PaddedBlockCipherImpl(
      pc.PKCS7Padding(), pc.CBCBlockCipher(pc.AESEngine()))
    ..init(
        false,
        pc.PaddedBlockCipherParameters(
            pc.ParametersWithIV(
                pc.KeyParameter(key), Uint8List.sublistView(data, 0, 16)),
            null));
  return cipher.process(Uint8List.sublistView(data, 16));
}

/// HMAC-SHA256(masterKey, 'calcsafe-key-check'). Lets us confirm an unwrapped
/// master key is the right one without storing any PIN-derived verifier.
Uint8List computeMasterKeyCheck(Uint8List masterKey) {
  final mac = Hmac(sha256, masterKey).convert(utf8.encode('calcsafe-key-check'));
  return Uint8List.fromList(mac.bytes);
}

/// Constant-time byte comparison.
bool constantTimeEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}

/// Recovery answers are compared case-insensitively, ignoring surrounding
/// whitespace (same semantics as the old plaintext comparison).
String normalizeRecoveryAnswer(String answer) => answer.trim().toLowerCase();

Uint8List secureRandomBytes(int length) {
  final rng = Random.secure();
  return Uint8List.fromList(List<int>.generate(length, (_) => rng.nextInt(256)));
}

// ═════════════════════════════════════════════════════════════════════════
// Key slots
// ═════════════════════════════════════════════════════════════════════════

/// The master key wrapped under a secret-derived key.
class KeySlot {
  final Uint8List salt;
  final Uint8List wrapped;
  final KdfParams params;

  const KeySlot(
      {required this.salt, required this.wrapped, required this.params});
}

Future<KeySlot> wrapMasterKey(
  Uint8List masterKey,
  String secret,
  KdfParams params, {
  KdfRunner kdf = deriveArgon2idAsync,
}) async {
  final salt = secureRandomBytes(16);
  final wrapKey = await kdf(secret, salt, params);
  return KeySlot(
      salt: salt, wrapped: aesCbcEncrypt(masterKey, wrapKey), params: params);
}

/// Returns the master key if [secret] opens [slot] and the result matches
/// [expectedCheck]; otherwise null.
Future<Uint8List?> unwrapMasterKey(
  KeySlot slot,
  String secret,
  Uint8List expectedCheck, {
  KdfRunner kdf = deriveArgon2idAsync,
}) async {
  final wrapKey = await kdf(secret, slot.salt, slot.params);
  final Uint8List mk;
  try {
    mk = aesCbcDecrypt(slot.wrapped, wrapKey);
  } catch (_) {
    return null; // wrong key → bad padding (most of the time)
  }
  if (mk.length != 32) return null;
  if (!constantTimeEquals(computeMasterKeyCheck(mk), expectedCheck)) {
    return null;
  }
  return mk;
}

// ═════════════════════════════════════════════════════════════════════════
// Persistent store abstraction + key manager
// ═════════════════════════════════════════════════════════════════════════

/// Minimal persistent key/value interface used by [VaultKeyManager].
abstract class KeyValueStore {
  /// Raw stored value (no defaults applied); null when missing.
  Object? read(String key);

  /// Apply all [updates] in a single durable write. A `null` value removes
  /// the key. Must throw if the data could not be persisted.
  Future<void> writeAll(Map<String, Object?> updates);
}

/// In-memory [KeyValueStore] (tests, tooling).
class MemoryKeyValueStore implements KeyValueStore {
  final Map<String, Object?> data;
  MemoryKeyValueStore([Map<String, Object?>? initial])
      : data = {...?initial};

  @override
  Object? read(String key) => data[key];

  @override
  Future<void> writeAll(Map<String, Object?> updates) async {
    updates.forEach((k, v) => v == null ? data.remove(k) : data[k] = v);
  }
}

/// Settings keys used by the key manager.
abstract final class VaultKeys {
  static const kdfVersion = 'kdfVersion';
  static const kdfParams = 'kdfParams';
  static const masterKeySalt = 'masterKeySalt';
  static const encryptedMasterKey = 'encryptedMasterKey';
  static const masterKeyCheck = 'masterKeyCheck';
  static const legacyPasswordHash = 'passwordHash';
  static const legacyVaultPin = 'vaultPin';

  static const recoverySalt = 'recoverySalt';
  static const recoveryEncryptedMasterKey = 'recoveryEncryptedMasterKey';
  static const recoveryKdfParams = 'recoveryKdfParams';
  static const legacyRecoveryAnswer = 'recoveryAnswer';

  static const fakePinHash = 'fakeVaultPinHash';
  static const fakePinSalt = 'fakeVaultPinSalt';
  static const fakePinKdfParams = 'fakeVaultPinKdfParams';
  static const legacyFakePin = 'fakeVaultPin';
  static const fakeVaultEnabled = 'fakeVaultEnabled';
}

/// Result of a [VaultKeyManager.unlock] call.
class UnlockResult {
  final Uint8List masterKey;

  /// True if the stored slot was upgraded from the legacy scheme.
  final bool migrated;
  const UnlockResult(this.masterKey, {this.migrated = false});
}

/// All master-key / PIN / recovery / fake-PIN state transitions.
class VaultKeyManager {
  final KeyValueStore store;
  final KdfParams params;
  final KdfRunner kdf;

  /// Legacy PIN search; injectable so tests don't have to scan 10^8 PINs.
  final Future<String?> Function(Uint8List salt, String hash) legacyPinSearch;

  VaultKeyManager(
    this.store, {
    this.params = KdfParams.defaults,
    this.kdf = deriveArgon2idAsync,
    Future<String?> Function(Uint8List salt, String hash)? legacyPinSearch,
  }) : legacyPinSearch = legacyPinSearch ??
            ((salt, hash) => Isolate.run(() => legacyFindPin(salt, hash)));

  // ── Introspection ──────────────────────────────────────────────────────

  String _str(String key) {
    final v = store.read(key);
    return v is String ? v : '';
  }

  int get kdfVersion {
    final v = store.read(VaultKeys.kdfVersion);
    return v is int ? v : 1;
  }

  bool get hasVault => _str(VaultKeys.encryptedMasterKey).isNotEmpty;

  bool get hasRecoverySlot =>
      _str(VaultKeys.recoveryEncryptedMasterKey).isNotEmpty &&
      _str(VaultKeys.recoverySalt).isNotEmpty;

  bool get hasLegacyRecoveryAnswer =>
      _str(VaultKeys.legacyRecoveryAnswer).isNotEmpty;

  /// Whether the recovery flow can be offered at all.
  bool get hasRecovery => hasRecoverySlot || hasLegacyRecoveryAnswer;

  KdfParams _paramsAt(String key) =>
      KdfParams.fromJson(store.read(key)) ?? params;

  Uint8List? get _check {
    final c = _str(VaultKeys.masterKeyCheck);
    return c.isEmpty ? null : base64Decode(c);
  }

  // ── Slot persistence helpers ───────────────────────────────────────────

  Future<Map<String, Object?>> _pinSlotUpdates(
      Uint8List masterKey, String pin) async {
    final slot = await wrapMasterKey(masterKey, pin, params, kdf: kdf);
    return {
      VaultKeys.kdfVersion: kCurrentKdfVersion,
      VaultKeys.kdfParams: params.toJson(),
      VaultKeys.masterKeySalt: base64Encode(slot.salt),
      VaultKeys.encryptedMasterKey: base64Encode(slot.wrapped),
      VaultKeys.masterKeyCheck: base64Encode(computeMasterKeyCheck(masterKey)),
      VaultKeys.legacyPasswordHash: null,
      VaultKeys.legacyVaultPin: null,
    };
  }

  Future<Map<String, Object?>> _recoverySlotUpdates(
      Uint8List masterKey, String answer) async {
    final slot = await wrapMasterKey(
        masterKey, normalizeRecoveryAnswer(answer), params,
        kdf: kdf);
    return {
      VaultKeys.recoverySalt: base64Encode(slot.salt),
      VaultKeys.recoveryEncryptedMasterKey: base64Encode(slot.wrapped),
      VaultKeys.recoveryKdfParams: params.toJson(),
      VaultKeys.legacyRecoveryAnswer: null,
    };
  }

  /// Extra updates to apply after any successful master-key recovery:
  /// legacy plaintext recovery answer → recovery slot.
  Future<Map<String, Object?>> _postUnlockMigrations(Uint8List mk) async {
    final updates = <String, Object?>{};
    if (hasLegacyRecoveryAnswer) {
      updates.addAll(await _recoverySlotUpdates(
          mk, _str(VaultKeys.legacyRecoveryAnswer)));
    }
    return updates;
  }

  // ── Create / unlock ────────────────────────────────────────────────────

  /// Create a brand-new vault. Refuses to overwrite an existing master key.
  Future<Uint8List> createVault(String pin) async {
    if (hasVault) {
      throw StateError('A vault already exists; refusing to replace its key');
    }
    final mk = secureRandomBytes(32);
    await store.writeAll(await _pinSlotUpdates(mk, pin));
    return mk;
  }

  /// Verify [pin] and return the master key, or null. Transparently upgrades
  /// a legacy slot and migrates a plaintext recovery answer.
  Future<UnlockResult?> unlock(String pin) async {
    if (!hasVault) return null;
    if (kdfVersion >= 2) {
      final mk = await _unlockV2(pin);
      if (mk == null) return null;
      final updates = await _postUnlockMigrations(mk);
      if (updates.isNotEmpty) await _tryWrite(updates);
      return UnlockResult(mk);
    }

    final mk = _unlockLegacy(pin);
    if (mk == null) return null;
    // Both derivations run concurrently on background isolates.
    final parts = await Future.wait([
      _pinSlotUpdates(mk, pin),
      _postUnlockMigrations(mk),
    ]);
    final ok = await _tryWrite({...parts[0], ...parts[1]});
    return UnlockResult(mk, migrated: ok);
  }

  /// Migration writes must never turn a correct PIN into a failed unlock:
  /// if persisting fails we keep the old (still valid) data and retry on the
  /// next unlock.
  Future<bool> _tryWrite(Map<String, Object?> updates) async {
    try {
      await store.writeAll(updates);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<Uint8List?> _unlockV2(String pin) async {
    final check = _check;
    final salt = _str(VaultKeys.masterKeySalt);
    if (check == null || salt.isEmpty) return null;
    final slot = KeySlot(
      salt: base64Decode(salt),
      wrapped: base64Decode(_str(VaultKeys.encryptedMasterKey)),
      params: _paramsAt(VaultKeys.kdfParams),
    );
    return unwrapMasterKey(slot, pin, check, kdf: kdf);
  }

  Uint8List? _unlockLegacy(String pin) {
    try {
      final saltB64 = _str(VaultKeys.masterKeySalt);
      final storedHash = _str(VaultKeys.legacyPasswordHash);
      if (saltB64.isEmpty || storedHash.isEmpty) return null;
      final salt = base64Decode(saltB64);
      final hash = legacyHashPassword(pin, salt);
      if (!constantTimeEquals(utf8.encode(hash), utf8.encode(storedHash))) {
        return null;
      }
      final mk = aesCbcDecrypt(base64Decode(_str(VaultKeys.encryptedMasterKey)),
          legacyDeriveKey(pin, salt));
      return mk.length == 32 ? mk : null;
    } catch (_) {
      return null;
    }
  }

  // ── PIN change ─────────────────────────────────────────────────────────

  /// Re-wrap an already-unlocked [masterKey] under [newPin]. Never generates
  /// a new master key.
  Future<void> setPin(Uint8List masterKey, String newPin) async {
    final check = _check;
    if (check != null &&
        !constantTimeEquals(computeMasterKeyCheck(masterKey), check)) {
      throw StateError('Master key does not match stored vault');
    }
    final updates = {
      ...await _pinSlotUpdates(masterKey, newPin),
      ...await _postUnlockMigrations(masterKey),
    };
    await store.writeAll(updates);
  }

  /// Returns the master key on success, null if [oldPin] is wrong.
  Future<Uint8List?> changePin(String oldPin, String newPin) async {
    final res = await unlock(oldPin);
    if (res == null) return null;
    await setPin(res.masterKey, newPin);
    return res.masterKey;
  }

  // ── Recovery ───────────────────────────────────────────────────────────

  /// Set / replace the recovery answer. Requires the unlocked master key.
  Future<void> setRecoveryAnswer(Uint8List masterKey, String answer) async {
    if (normalizeRecoveryAnswer(answer).isEmpty) {
      throw ArgumentError('Recovery answer must not be empty');
    }
    final check = _check;
    if (check != null &&
        !constantTimeEquals(computeMasterKeyCheck(masterKey), check)) {
      throw StateError('Master key does not match stored vault');
    }
    await store.writeAll(await _recoverySlotUpdates(masterKey, answer));
  }

  /// Recover the master key with the recovery answer, or null.
  ///
  /// For a legacy vault that has only a plaintext answer (owner never
  /// unlocked since the upgrade), the answer is compared against it and the
  /// legacy PIN is recovered from the old verifier so the master key — and
  /// therefore every file — survives.
  Future<Uint8List?> unlockWithRecoveryAnswer(String answer) async {
    if (!hasVault) return null;
    if (hasRecoverySlot) {
      final check = _check;
      if (check == null) {
        // Legacy PIN slot but a recovery slot exists (e.g. restored backup):
        // can't verify via HMAC, so derive the check on legacy unlock only.
        return null;
      }
      final slot = KeySlot(
        salt: base64Decode(_str(VaultKeys.recoverySalt)),
        wrapped: base64Decode(_str(VaultKeys.recoveryEncryptedMasterKey)),
        params: _paramsAt(VaultKeys.recoveryKdfParams),
      );
      return unwrapMasterKey(slot, normalizeRecoveryAnswer(answer), check,
          kdf: kdf);
    }

    if (hasLegacyRecoveryAnswer && kdfVersion < 2) {
      final stored = normalizeRecoveryAnswer(_str(VaultKeys.legacyRecoveryAnswer));
      if (!constantTimeEquals(utf8.encode(normalizeRecoveryAnswer(answer)),
          utf8.encode(stored))) {
        return null;
      }
      final saltB64 = _str(VaultKeys.masterKeySalt);
      final hash = _str(VaultKeys.legacyPasswordHash);
      if (saltB64.isEmpty || hash.isEmpty) return null;
      final pin = await legacyPinSearch(base64Decode(saltB64), hash);
      if (pin == null) return null;
      return _unlockLegacy(pin);
    }
    return null;
  }

  // ── Fake vault PIN ─────────────────────────────────────────────────────

  bool get hasFakePin =>
      _str(VaultKeys.fakePinHash).isNotEmpty ||
      _legacyFakePinToKeep().isNotEmpty;

  /// The legacy plaintext fake PIN worth preserving. The old default '0000'
  /// is only honoured if the user actually enabled the fake vault.
  String _legacyFakePinToKeep() {
    final plain = _str(VaultKeys.legacyFakePin);
    if (plain.isEmpty) return '';
    final enabled = store.read(VaultKeys.fakeVaultEnabled) == true;
    if (plain == '0000' && !enabled) return '';
    return plain;
  }

  Future<Map<String, Object?>> _fakePinUpdates(String pin) async {
    final salt = secureRandomBytes(16);
    final hash = await kdf('fake-vault:$pin', salt, params);
    return {
      VaultKeys.fakePinHash: base64Encode(hash),
      VaultKeys.fakePinSalt: base64Encode(salt),
      VaultKeys.fakePinKdfParams: params.toJson(),
      VaultKeys.legacyFakePin: null,
    };
  }

  /// Store a salted Argon2id hash of [pin]; null/empty clears the fake PIN.
  Future<void> setFakePin(String? pin) async {
    if (pin == null || pin.isEmpty) {
      await store.writeAll({
        VaultKeys.fakePinHash: null,
        VaultKeys.fakePinSalt: null,
        VaultKeys.fakePinKdfParams: null,
        VaultKeys.legacyFakePin: null,
      });
      return;
    }
    await store.writeAll(await _fakePinUpdates(pin));
  }

  Future<bool> verifyFakePin(String pin) async {
    final hashB64 = _str(VaultKeys.fakePinHash);
    if (hashB64.isNotEmpty) {
      final salt = base64Decode(_str(VaultKeys.fakePinSalt));
      final hash = await kdf(
          'fake-vault:$pin', salt, _paramsAt(VaultKeys.fakePinKdfParams));
      return constantTimeEquals(hash, base64Decode(hashB64));
    }
    final legacy = _legacyFakePinToKeep();
    if (legacy.isEmpty) return false;
    final ok = constantTimeEquals(utf8.encode(pin), utf8.encode(legacy));
    if (ok) await _tryWrite(await _fakePinUpdates(pin));
    return ok;
  }

  /// Replace a plaintext fake PIN with its hash (or drop the unused default).
  Future<void> migrateFakePin() async {
    if (store.read(VaultKeys.legacyFakePin) == null) return;
    if (_str(VaultKeys.fakePinHash).isNotEmpty) {
      await _tryWrite({VaultKeys.legacyFakePin: null});
      return;
    }
    final keep = _legacyFakePinToKeep();
    if (keep.isEmpty) {
      await _tryWrite({VaultKeys.legacyFakePin: null});
    } else {
      await _tryWrite(await _fakePinUpdates(keep));
    }
  }
}
