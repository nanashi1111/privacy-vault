import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'atomic_file.dart';
import 'vault_key_core.dart' show KeyValueStore;
import 'vault_path_service.dart';

/// Persistent key-value settings for the vault app.
class SettingsService {
  SettingsService._();

  static Map<String, dynamic> _data = {};
  static bool _initialized = false;

  // ── Defaults ────────────────────────────────────────────────────────

  static const _defaults = <String, dynamic>{
    'recycleBinEnabled': true,
    'showHighestQuality': false,
    'slideshowInterval': 3,
    'slideshowTransition': 'Natural',
    'slideshowRandomPlay': false,
    'shakeClose': false,
    'playVideoMode': true,
    'encryptionMode': 'Always Ask', // Encryption | Hidden | Always Ask
    'screenOffAction': 'Lock Again', // No Action | Lock Again | Go to Home Screen
    'tempFileDeletion': 'on_lock', // on_lock | on_exit
    'lockType': 'PIN',
    'vaultPin': '', // legacy — password now managed by CryptoService
    'isSetupComplete': false,
    'encryptedMasterKey': '',
    'masterKeySalt': '',
    // Key material (kdfVersion, masterKeyCheck, recovery slot, fake-PIN hash)
    // is managed by CryptoService and intentionally has no defaults here.
    'recoveryQuestion': "Where's my birthplace?",
    'language': 'English',
    'equalsMode': 'Short Press', // Short Press | Long Press
    'fingerprintUnlock': false,
    // Advanced
    'intruderSelfie': false,
    'breakInAlert': false,
    'wrongPasswordMaxAttempts': 5, // 4, 5, 6, 7
    'fakeVaultEnabled': false,
    'screenDownToClose': false,
    // Camera
    'cameraQuality': 'High',
    'cameraSaveLocation': 'Pictures',
    // Theme
    'themeColor': 'Teal',
    'isDarkMode': true,
    // Calculator disguise style
    'calculatorStyle': 'Classic',
    // Launcher icon
    'launcherIcon': 'calculator',
  };

  // ── Init / Load / Save ──────────────────────────────────────────────

  static Future<void> init({bool force = false}) async {
    if (_initialized && !force) return;
    await _load();
    _initialized = true;
  }

  static Future<String> _filePath() async {
    final dir = await VaultPathService.getVaultDir();
    return '${dir.path}/settings.json';
  }

  /// True when settings.json exists but neither it nor its backup could be
  /// read. While set, nothing is written back so the on-disk data (which may
  /// still be recoverable, e.g. storage not yet accessible) is never
  /// overwritten with defaults. Cleared by a successful [init] (force).
  static bool _loadFailed = false;
  static bool get loadFailed => _loadFailed;

  static Future<void> _load() async {
    try {
      final path = await _filePath();
      final loaded = await AtomicFile.read<Map<String, dynamic>>(
        path,
        (json) => Map<String, dynamic>.from(jsonDecode(json) as Map),
      );
      _data = loaded ?? Map<String, dynamic>.from(_defaults);
      _loadFailed = false;
    } catch (e) {
      debugPrint('SettingsService._load error: $e');
      _data = Map<String, dynamic>.from(_defaults);
      _loadFailed = true;
    }
  }

  /// Persist [_data]. Throws on failure (callers that don't care catch).
  static Future<void> _saveOrThrow() async {
    if (_loadFailed) {
      throw StateError(
          'settings.json could not be loaded; refusing to overwrite it');
    }
    final path = await _filePath();
    final json = const JsonEncoder.withIndent('  ').convert(_data);
    await AtomicFile.writeString(path, json);
  }

  static Future<void> _save() async {
    try {
      await _saveOrThrow();
    } catch (e) {
      debugPrint('SettingsService._save error: $e');
    }
  }

  // ── Accessors ───────────────────────────────────────────────────────

  static T get<T>(String key) {
    return (_data[key] ?? _defaults[key]) as T;
  }

  static Future<void> set<T>(String key, T value) async {
    _data[key] = value;
    await _save();
  }

  /// Raw stored value without defaults (null when missing).
  static Object? getRaw(String key) => _data[key];

  /// Apply several updates (null removes a key) in one atomic write.
  /// Unlike [set], this throws if the data could not be persisted and rolls
  /// the in-memory state back, so security-critical fields (wrapped keys,
  /// salts) can never get out of sync with disk.
  static Future<void> setAll(Map<String, Object?> updates) async {
    final before = Map<String, dynamic>.from(_data);
    updates.forEach((k, v) => v == null ? _data.remove(k) : _data[k] = v);
    try {
      await _saveOrThrow();
    } catch (_) {
      _data = before;
      rethrow;
    }
    // Write a second time so settings.json.bak doesn't keep the superseded
    // secrets (old PIN slot, legacy passwordHash, plaintext recovery answer).
    try {
      await _saveOrThrow();
    } catch (e) {
      debugPrint('SettingsService.setAll backup scrub failed: $e');
    }
  }

  // ── Typed helpers ───────────────────────────────────────────────────

  static bool getBool(String key) => get<bool>(key);
  static int getInt(String key) => get<int>(key);
  static String getString(String key) => get<String>(key);
}

/// [KeyValueStore] adapter over [SettingsService] for the key manager.
class SettingsKeyValueStore implements KeyValueStore {
  const SettingsKeyValueStore();

  @override
  Object? read(String key) => SettingsService.getRaw(key);

  @override
  Future<void> writeAll(Map<String, Object?> updates) =>
      SettingsService.setAll(updates);
}
