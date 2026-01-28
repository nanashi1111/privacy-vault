import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter/foundation.dart';
import 'package:pointycastle/export.dart' as pc;

import 'settings_service.dart';
import 'vault_key_core.dart';

// ── Top-level functions for compute() isolate ─────────────────────────────
// These must be top-level (not class methods) so they can be passed to compute().

/// Thrown when a crypto operation is attempted while the vault is locked
/// (i.e. `_masterKey` has not been loaded yet via `unlock()`). Recoverable —
/// callers should catch this and prompt the user to re-enter their PIN.
class VaultLockedException implements Exception {
  const VaultLockedException();
  @override
  String toString() => 'Vault is locked';
}

/// Encrypt data in a background isolate.  Expects a map with 'data' and 'key'.
Uint8List _isolateEncryptFile(Map<String, Uint8List> args) {
  final data = args['data']!;
  final masterKey = args['key']!;

  final iv = enc.IV.fromSecureRandom(16);
  final key = enc.Key(Uint8List.fromList(masterKey));
  final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));

  final encrypted = encrypter.encryptBytes(data, iv: iv);

  final result = Uint8List(16 + encrypted.bytes.length);
  result.setRange(0, 16, iv.bytes);
  result.setRange(16, result.length, encrypted.bytes);
  return result;
}

/// Decrypt data in a background isolate.  Expects a map with 'data' and 'key'.
Uint8List _isolateDecryptFile(Map<String, Uint8List> args) {
  final data = args['data']!;
  final masterKey = args['key']!;

  final iv = enc.IV(Uint8List.fromList(data.sublist(0, 16)));
  final ciphertext = enc.Encrypted(Uint8List.fromList(data.sublist(16)));
  final key = enc.Key(Uint8List.fromList(masterKey));
  final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));

  final decrypted = encrypter.decryptBytes(ciphertext, iv: iv);
  return Uint8List.fromList(decrypted);
}

/// Streaming file-to-file AES-256-CBC encrypt. Reads input in 64 KB chunks so
/// peak memory stays bounded regardless of file size — required for large
/// media (videos), where loading the whole file into a Uint8List OOMs.
///
/// Output format matches [_isolateEncryptFile]: 16-byte IV + AES-CBC + PKCS7.
void _isolateEncryptFileToFile(Map<String, Object> args) {
  final inputPath = args['input'] as String;
  final outputPath = args['output'] as String;
  final masterKey = args['key'] as Uint8List;

  final input = File(inputPath).openSync(mode: FileMode.read);
  final output = File(outputPath).openSync(mode: FileMode.writeOnly);

  try {
    final iv = Uint8List(16);
    final rng = Random.secure();
    for (var i = 0; i < 16; i++) {
      iv[i] = rng.nextInt(256);
    }
    output.writeFromSync(iv);

    final cipher = pc.CBCBlockCipher(pc.AESEngine())
      ..init(true, pc.ParametersWithIV(pc.KeyParameter(masterKey), iv));

    const chunkSize = 64 * 1024;
    final inBuf = Uint8List(chunkSize);
    var leftover = Uint8List(0);

    while (true) {
      final read = input.readIntoSync(inBuf);
      if (read == 0) break;

      final combined = Uint8List(leftover.length + read)
        ..setRange(0, leftover.length, leftover)
        ..setRange(leftover.length, leftover.length + read, inBuf);

      final completeBlocks = combined.length ~/ 16;
      final processedLen = completeBlocks * 16;

      if (completeBlocks > 0) {
        final encrypted = Uint8List(processedLen);
        for (var i = 0; i < completeBlocks; i++) {
          cipher.processBlock(combined, i * 16, encrypted, i * 16);
        }
        output.writeFromSync(encrypted);
      }

      leftover = Uint8List.sublistView(combined, processedLen);
    }

    // PKCS7 pad the final partial block (always 1..16 bytes appended).
    final padLen = 16 - leftover.length;
    final finalBlock = Uint8List(16)
      ..setRange(0, leftover.length, leftover)
      ..fillRange(leftover.length, 16, padLen);
    final outBlock = Uint8List(16);
    cipher.processBlock(finalBlock, 0, outBlock, 0);
    output.writeFromSync(outBlock);
  } finally {
    input.closeSync();
    output.closeSync();
  }
}

/// Streaming file-to-file AES-256-CBC decrypt. Companion to
/// [_isolateEncryptFileToFile].
void _isolateDecryptFileToFile(Map<String, Object> args) {
  final inputPath = args['input'] as String;
  final outputPath = args['output'] as String;
  final masterKey = args['key'] as Uint8List;

  final input = File(inputPath).openSync(mode: FileMode.read);
  final output = File(outputPath).openSync(mode: FileMode.writeOnly);

  try {
    final iv = Uint8List(16);
    final ivRead = input.readIntoSync(iv);
    if (ivRead != 16) {
      throw const FormatException('Encrypted file is too short to contain IV');
    }

    final cipher = pc.CBCBlockCipher(pc.AESEngine())
      ..init(false, pc.ParametersWithIV(pc.KeyParameter(masterKey), iv));

    const chunkSize = 64 * 1024;
    final inBuf = Uint8List(chunkSize);
    var leftover = Uint8List(0);
    Uint8List? pendingFinalBlock;

    while (true) {
      final read = input.readIntoSync(inBuf);
      if (read == 0) break;

      final combined = Uint8List(leftover.length + read)
        ..setRange(0, leftover.length, leftover)
        ..setRange(leftover.length, leftover.length + read, inBuf);

      // Always hold back the last complete block — it might be the padded
      // final block, which needs PKCS7 stripping.
      final totalBlocks = combined.length ~/ 16;
      final blocksToEmit = totalBlocks > 0 ? totalBlocks - 1 : 0;
      final processedLen = blocksToEmit * 16;

      if (blocksToEmit > 0) {
        if (pendingFinalBlock != null) {
          // Previous "pending" block turned out to not be final — emit it.
          output.writeFromSync(pendingFinalBlock);
          pendingFinalBlock = null;
        }
        final decrypted = Uint8List(processedLen);
        for (var i = 0; i < blocksToEmit; i++) {
          cipher.processBlock(combined, i * 16, decrypted, i * 16);
        }
        output.writeFromSync(decrypted);
      }

      // Decrypt the held-back block now and stash it; might be final.
      if (totalBlocks > 0) {
        final lastBlockOffset = (totalBlocks - 1) * 16;
        if (pendingFinalBlock != null) {
          output.writeFromSync(pendingFinalBlock);
        }
        pendingFinalBlock = Uint8List(16);
        cipher.processBlock(combined, lastBlockOffset, pendingFinalBlock, 0);
      }

      leftover = Uint8List.sublistView(combined, totalBlocks * 16);
    }

    if (pendingFinalBlock == null || leftover.isNotEmpty) {
      throw const FormatException('Encrypted file is malformed');
    }

    // Strip PKCS7 padding from the final block.
    final padLen = pendingFinalBlock[15];
    if (padLen < 1 || padLen > 16) {
      throw const FormatException('Invalid PKCS7 padding');
    }
    if (padLen < 16) {
      output.writeFromSync(
        Uint8List.sublistView(pendingFinalBlock, 0, 16 - padLen),
      );
    }
  } finally {
    input.closeSync();
    output.closeSync();
  }
}

/// AES-256-CBC encryption service.
///
/// Architecture:
/// 1. On first setup, a random 32-byte **master key** is generated.
/// 2. The master key is wrapped (AES-256-CBC) under a key derived from the
///    user's PIN with **Argon2id** (see [VaultKeyManager]). Correctness of a
///    PIN is established by unwrapping and checking `masterKeyCheck` =
///    HMAC-SHA256(masterKey, 'calcsafe-key-check'); no PIN verifier is stored.
/// 3. An optional **recovery slot** wraps the same master key under
///    Argon2id(normalized recovery answer), so recovery never loses data.
/// 4. Each file is encrypted with AES-256-CBC using the master key + a random
///    16-byte IV (prepended to the ciphertext).
///
/// Legacy vaults (SHA-256 derivation + `passwordHash`) are upgraded
/// transparently on the first successful unlock.
class CryptoService {
  CryptoService._();

  /// The decrypted master key, available only while the vault is unlocked.
  static Uint8List? _masterKey;

  /// Whether the service has been unlocked (master key is in memory).
  static bool get isUnlocked => _masterKey != null;

  static VaultKeyManager get _keys =>
      VaultKeyManager(const SettingsKeyValueStore());

  // ── Setup (first launch) ───────────────────────────────────────────────

  /// Generate a new master key, wrap it with the user's password, and
  /// persist everything to settings. Call this once during first-time setup.
  ///
  /// Throws [StateError] if a vault already exists (its master key would be
  /// replaced, making every encrypted file unreadable) or if settings could
  /// not be loaded/persisted.
  static Future<void> setupNewVault(String password) async {
    if (SettingsService.loadFailed) {
      throw StateError('Settings unreadable; refusing to create a new vault');
    }
    _masterKey = await _keys.createVault(password);
  }

  // ── Unlock / Lock ──────────────────────────────────────────────────────

  /// Verify the password and load the master key into memory.
  /// Returns `true` if the password is correct. The Argon2id derivation runs
  /// on a background isolate. Legacy vaults are migrated on success.
  static Future<bool> unlock(String password) async {
    try {
      final result = await _keys.unlock(password);
      if (result == null) return false;
      _masterKey = result.masterKey;
      if (result.migrated) {
        debugPrint('CryptoService: migrated vault key to Argon2id');
      }
      unawaited(migrateFakePinIfNeeded());
      return true;
    } catch (e) {
      debugPrint('CryptoService.unlock error: $e');
      return false;
    }
  }

  /// Whether the password-recovery flow can be offered.
  static bool get hasRecoveryAnswer => _keys.hasRecovery;

  /// Unlock using the recovery answer (loads the master key into memory).
  /// Follow with [resetPasswordAfterRecovery].
  static Future<bool> unlockWithRecoveryAnswer(String answer) async {
    try {
      final mk = await _keys.unlockWithRecoveryAnswer(answer);
      if (mk == null) return false;
      _masterKey = mk;
      return true;
    } catch (e) {
      debugPrint('CryptoService.unlockWithRecoveryAnswer error: $e');
      return false;
    }
  }

  /// Re-wrap the in-memory master key under [newPassword] (after recovery).
  /// Never generates a new master key. Throws if locked or not persisted.
  static Future<void> resetPasswordAfterRecovery(String newPassword) async {
    final mk = _masterKey;
    if (mk == null) throw const VaultLockedException();
    await _keys.setPin(mk, newPassword);
  }

  /// Set or replace the recovery answer. Requires the vault to be unlocked.
  static Future<void> setRecoveryAnswer(String answer) async {
    final mk = _masterKey;
    if (mk == null) throw const VaultLockedException();
    await _keys.setRecoveryAnswer(mk, answer);
  }

  // ── Fake vault PIN ─────────────────────────────────────────────────────

  static bool get hasFakeVaultPin => _keys.hasFakePin;

  static Future<bool> verifyFakeVaultPin(String pin) async {
    try {
      return await _keys.verifyFakePin(pin);
    } catch (e) {
      debugPrint('CryptoService.verifyFakeVaultPin error: $e');
      return false;
    }
  }

  /// Store a salted hash of the fake PIN (null/empty clears it).
  static Future<void> setFakeVaultPin(String? pin) => _keys.setFakePin(pin);

  static Future<void>? _fakeMigration;

  /// Replace a legacy plaintext fake PIN with a salted hash. Safe to call
  /// repeatedly / concurrently.
  static Future<void> migrateFakePinIfNeeded() {
    final running = _fakeMigration;
    if (running != null) return running;
    final future = _runFakeMigration();
    _fakeMigration = future;
    return future.whenComplete(() {
      if (identical(_fakeMigration, future)) _fakeMigration = null;
    });
  }

  static Future<void> _runFakeMigration() async {
    await Future<void>.value(); // always complete asynchronously
    try {
      if (!SettingsService.loadFailed) await _keys.migrateFakePin();
    } catch (e) {
      debugPrint('CryptoService.migrateFakePinIfNeeded error: $e');
    }
  }

  /// Clear master key from memory (lock the vault).
  static void lock() {
    _masterKey = null;
  }

  // ── File Encryption / Decryption ───────────────────────────────────────

  /// Encrypt file data with AES-256-CBC using the master key.
  /// Returns: [16-byte IV] + [ciphertext].
  /// Each call generates a fresh random IV, so every file is uniquely encrypted.
  static Uint8List encryptFile(Uint8List data) {
    if (_masterKey == null) {
      throw const VaultLockedException();
    }

    final iv = enc.IV.fromSecureRandom(16);
    final key = enc.Key(Uint8List.fromList(_masterKey!));
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));

    final encrypted = encrypter.encryptBytes(data, iv: iv);

    // Prepend IV to ciphertext
    final result = Uint8List(16 + encrypted.bytes.length);
    result.setRange(0, 16, iv.bytes);
    result.setRange(16, result.length, encrypted.bytes);
    return result;
  }

  /// Decrypt file data. Expects the format produced by [encryptFile]:
  /// first 16 bytes = IV, rest = ciphertext.
  static Uint8List decryptFile(Uint8List data) {
    if (_masterKey == null) {
      throw const VaultLockedException();
    }

    if (data.length < 17) {
      throw ArgumentError('Data too short to contain IV + ciphertext');
    }

    final iv = enc.IV(Uint8List.fromList(data.sublist(0, 16)));
    final ciphertext = enc.Encrypted(Uint8List.fromList(data.sublist(16)));
    final key = enc.Key(Uint8List.fromList(_masterKey!));
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));

    final decrypted = encrypter.decryptBytes(ciphertext, iv: iv);
    return Uint8List.fromList(decrypted);
  }

  // ── Async File Encryption / Decryption (background isolate) ────────────

  /// Encrypt file data on a background isolate.  Use this for large files
  /// (videos, photos) to avoid blocking the UI thread.
  static Future<Uint8List> encryptFileAsync(Uint8List data) async {
    if (_masterKey == null) {
      throw const VaultLockedException();
    }
    return compute(_isolateEncryptFile, {
      'data': data,
      'key': Uint8List.fromList(_masterKey!),
    });
  }

  /// Decrypt file data on a background isolate.
  static Future<Uint8List> decryptFileAsync(Uint8List data) async {
    if (_masterKey == null) {
      throw const VaultLockedException();
    }
    if (data.length < 17) {
      throw ArgumentError('Data too short to contain IV + ciphertext');
    }
    return compute(_isolateDecryptFile, {
      'data': data,
      'key': Uint8List.fromList(_masterKey!),
    });
  }

  /// Streaming file-to-file encrypt. Use this for any file large enough that
  /// loading it as bytes risks OOM (videos, big photos). Memory is bounded
  /// to ~64 KB regardless of input size.
  static Future<void> encryptFileToFileAsync({
    required String inputPath,
    required String outputPath,
  }) async {
    if (_masterKey == null) {
      throw const VaultLockedException();
    }
    return compute(_isolateEncryptFileToFile, <String, Object>{
      'input': inputPath,
      'output': outputPath,
      'key': Uint8List.fromList(_masterKey!),
    });
  }

  /// Streaming file-to-file decrypt — companion to [encryptFileToFileAsync].
  static Future<void> decryptFileToFileAsync({
    required String inputPath,
    required String outputPath,
  }) async {
    if (_masterKey == null) {
      throw const VaultLockedException();
    }
    return compute(_isolateDecryptFileToFile, <String, Object>{
      'input': inputPath,
      'output': outputPath,
      'key': Uint8List.fromList(_masterKey!),
    });
  }

  // ── Password Change ────────────────────────────────────────────────────

  /// Change the vault password. This re-wraps the master key with the
  /// new password — no file re-encryption needed.
  /// Returns `true` on success, `false` if [oldPassword] is wrong or the new
  /// slot could not be persisted.
  static Future<bool> changePassword(
      String oldPassword, String newPassword) async {
    try {
      final mk = await _keys.changePin(oldPassword, newPassword);
      if (mk == null) return false;
      _masterKey = mk;
      return true;
    } catch (e) {
      debugPrint('CryptoService.changePassword error: $e');
      return false;
    }
  }

  /// Verify a password (without changing state). Runs the KDF.
  static Future<bool> verifyPassword(String password) async {
    try {
      return await _keys.unlock(password) != null;
    } catch (_) {
      return false;
    }
  }
}
