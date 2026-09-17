import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:vault_core/vault_core.dart';

/// Directory for plaintext copies that must leave the vault (e.g. "open with
/// external app"). Wiped on lock, on exit and unconditionally at startup.
abstract final class PlainTemp {
  static Directory? _dir;

  static Future<Directory> dir() async {
    if (_dir != null) return _dir!;
    final base = await getTemporaryDirectory();
    return _dir = Directory(p.join(base.path, 'privacy_vault_plain'));
  }

  /// A fresh, unique directory for one exported file.
  static Future<Directory> newSlot() async {
    final d = Directory(p.join((await dir()).path, randomId()));
    d.createSync(recursive: true);
    return d;
  }

  static Future<void> wipe() async {
    final d = await dir();
    if (!d.existsSync()) return;
    for (final e in d.listSync(recursive: true)) {
      if (e is File) {
        try {
          overwriteAndDelete(e.path);
        } catch (_) {}
      }
    }
    try {
      d.deleteSync(recursive: true);
    } catch (e) {
      debugPrint('PlainTemp.wipe: $e');
    }
  }
}

/// Copies sensitive text to the clipboard and clears it after a delay (and
/// on lock) if the clipboard still holds what we put there.
abstract final class ClipboardGuard {
  static String? _ours;
  static Timer? _timer;

  static Future<void> copy(String text, {required int clearAfterSeconds}) async {
    await Clipboard.setData(ClipboardData(text: text));
    _ours = text;
    _timer?.cancel();
    if (clearAfterSeconds > 0) {
      _timer = Timer(Duration(seconds: clearAfterSeconds), clearIfOurs);
    }
  }

  static Future<void> clearIfOurs() async {
    _timer?.cancel();
    final ours = _ours;
    if (ours == null) return;
    _ours = null;
    final cur = await Clipboard.getData(Clipboard.kTextPlain);
    if (cur?.text == ours) await Clipboard.setData(const ClipboardData(text: ''));
  }
}

/// Bridge to small pieces of native runner code (see macos/Runner/
/// MainFlutterWindow.swift and windows/runner/flutter_window.cpp):
/// - screen-capture protection
/// - system lock / sleep notifications
class NativeBridge {
  NativeBridge._();
  static final instance = NativeBridge._();
  static const _ch = MethodChannel('privacy_vault/native');

  final _systemLock = StreamController<String>.broadcast();

  /// Emits "screenLocked" / "sleep" / "sessionLocked".
  Stream<String> get systemEvents => _systemLock.stream;

  void init() {
    _ch.setMethodCallHandler((call) async {
      if (call.method == 'systemEvent') _systemLock.add(call.arguments as String);
      return null;
    });
  }

  Future<bool> setContentProtection(bool enabled) async {
    try {
      return await _ch.invokeMethod<bool>('setContentProtection', enabled) ?? false;
    } on MissingPluginException {
      return false; // Linux: not supported by compositors in general
    } on PlatformException {
      return false;
    }
  }

  bool get supportsContentProtection => Platform.isMacOS || Platform.isWindows;
}

/// Touch ID / Windows Hello unlock. The vault gets a "device" key slot whose
/// random KEK is stored in the OS keychain (Keychain / Credential Manager /
/// libsecret) and only released after a successful biometric prompt.
class BiometricUnlock {
  BiometricUnlock._();
  static final instance = BiometricUnlock._();

  final _auth = LocalAuthentication();
  final _storage = const FlutterSecureStorage(
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );

  String _keyFor(String vaultId) => 'pv.device.$vaultId';

  bool get platformSupported => Platform.isMacOS || Platform.isWindows;

  String get label => Platform.isMacOS ? 'Touch ID' : 'Windows Hello';

  Future<bool> available() async {
    if (!platformSupported) return false;
    try {
      return await _auth.isDeviceSupported() && await _auth.canCheckBiometrics;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _prompt(String reason) async {
    try {
      return await _auth.authenticate(localizedReason: reason, biometricOnly: false);
    } catch (e) {
      debugPrint('biometric prompt failed: $e');
      return false;
    }
  }

  Future<bool> isEnrolled(Vault vault) async =>
      vault.hasDeviceKey && await _storage.containsKey(key: _keyFor(vault.vaultId));

  Future<bool> isEnrolledFor(String vaultDir) async {
    try {
      final h = Vault.readHeader(vaultDir);
      return h.slots.any((s) => s.type == SlotType.device) &&
          await _storage.containsKey(key: _keyFor(h.vaultId));
    } catch (_) {
      return false;
    }
  }

  Future<void> enroll(Vault vault) async {
    if (!await _prompt('Enable $label for Privacy Vault')) {
      throw Exception('Authentication cancelled');
    }
    final kek = vault.enrollDeviceKey();
    try {
      await _storage.write(key: _keyFor(vault.vaultId), value: base64Encode(kek));
    } catch (e) {
      vault.removeDeviceKey();
      rethrow;
    } finally {
      VaultCrypto.wipe(kek);
    }
  }

  Future<void> disable(Vault vault) async {
    vault.removeDeviceKey();
    await _storage.delete(key: _keyFor(vault.vaultId));
  }

  Future<Vault?> unlock(String vaultDir) async {
    final h = Vault.readHeader(vaultDir);
    final stored = await _storage.read(key: _keyFor(h.vaultId));
    if (stored == null) return null;
    if (!await _prompt('Unlock Privacy Vault')) return null;
    final kek = base64Decode(stored);
    try {
      return await Vault.unlockWithDeviceKey(vaultDir, kek);
    } finally {
      VaultCrypto.wipe(kek);
    }
  }
}
