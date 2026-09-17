import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:vault_core/vault_core.dart';

/// A vault this installation knows about. Stored in the (unencrypted) app
/// config, so it holds only a path and a display label — never secrets.
class KnownVault {
  KnownVault({required this.path, required this.label, this.decoy = false});
  final String path;
  String label;

  /// Opened silently when the entered password matches it instead of the
  /// primary vault (duress / decoy vault).
  bool decoy;

  Map<String, dynamic> toJson() => {'path': path, 'label': label, 'decoy': decoy};
  factory KnownVault.fromJson(Map<String, dynamic> j) => KnownVault(
        path: j['path'] as String,
        label: j['label'] as String? ?? p.basename(j['path'] as String),
        decoy: j['decoy'] as bool? ?? false,
      );
}

enum CloseAction { lockAndHide, lockAndQuit }

enum OriginalsAction { ask, keep, delete }

/// How the locked app presents itself and is unlocked.
/// - calculator: disguised as a working calculator; PIN + "=" unlocks
/// - password:   standard password screen
/// - biometric:  Touch ID / Windows Hello prompt, password as fallback
enum UnlockMethod { calculator, password, biometric }

enum EqualsMode { shortPress, longPress }

/// App-level, non-secret preferences in `<AppSupport>/config.json`.
class AppConfig extends ChangeNotifier {
  AppConfig._(this._file);

  final File _file;
  late Directory supportDir;

  List<KnownVault> vaults = [];
  String? primaryVaultPath;
  int autoLockMinutes = 5; // 0 = never
  bool lockOnMinimize = false;
  bool lockOnSystemLock = true;
  CloseAction closeAction = CloseAction.lockAndHide;
  bool contentProtection = true;
  int clipboardClearSeconds = 30;
  int trashRetentionDays = 30;
  OriginalsAction afterImport = OriginalsAction.ask;
  ThemeMode themeMode = ThemeMode.dark; // CalcSafe default: dark
  String themeColor = 'Teal';
  String calculatorStyle = 'Classic';
  UnlockMethod unlockMethod = UnlockMethod.password;
  EqualsMode equalsMode = EqualsMode.shortPress;
  bool panicHotkey = true;

  /// Transient: show onboarding even though vaults exist ("add another").
  bool onboarding = false;

  // UI-level throttling of password guesses (offline attacks are bounded by
  // Argon2id, not by this).
  int failedAttempts = 0;
  DateTime? lockedUntil;

  /// Config backed by [dir] without path_provider (tests, debug self-test).
  factory AppConfig.inDirectory(Directory dir) =>
      AppConfig._(File(p.join(dir.path, 'config.json')))..supportDir = dir;

  static Future<AppConfig> load() async {
    final dir = await getApplicationSupportDirectory();
    dir.createSync(recursive: true);
    final cfg = AppConfig._(File(p.join(dir.path, 'config.json')))..supportDir = dir;
    try {
      final bytes = AtomicFile.read(cfg._file.path);
      if (bytes != null) cfg._fromJson(jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>);
    } catch (e) {
      debugPrint('config load failed, trying backup: $e');
      try {
        final b = AtomicFile.readBackup(cfg._file.path);
        if (b != null) cfg._fromJson(jsonDecode(utf8.decode(b)) as Map<String, dynamic>);
      } catch (_) {}
    }
    return cfg;
  }

  String get defaultVaultPath => p.join(supportDir.path, 'Vaults', 'Personal');

  KnownVault? get primary {
    for (final v in vaults) {
      if (v.path == primaryVaultPath) return v;
    }
    return vaults.where((v) => !v.decoy).firstOrNull;
  }

  KnownVault? get decoy => vaults.where((v) => v.decoy).firstOrNull;

  void addVault(KnownVault v, {bool makePrimary = false}) {
    vaults.removeWhere((x) => x.path == v.path);
    vaults.add(v);
    if (makePrimary) primaryVaultPath = v.path;
    onboarding = false;
    save();
  }

  void removeVault(String path) {
    vaults.removeWhere((v) => v.path == path);
    if (primaryVaultPath == path) primaryVaultPath = primary?.path;
    save();
  }

  /// Seconds the user must wait before the next attempt.
  Duration get throttleRemaining {
    final until = lockedUntil;
    if (until == null) return Duration.zero;
    final d = until.difference(DateTime.now());
    return d.isNegative ? Duration.zero : d;
  }

  void registerFailure() {
    failedAttempts++;
    if (failedAttempts >= 3) {
      final secs = (1 << (failedAttempts - 3).clamp(0, 9)) * 2; // 2s … ~17min
      lockedUntil = DateTime.now().add(Duration(seconds: secs.clamp(2, 600)));
    }
    save();
  }

  void registerSuccess() {
    failedAttempts = 0;
    lockedUntil = null;
    save();
  }

  void update(void Function(AppConfig c) change) {
    change(this);
    save();
  }

  void save() {
    try {
      AtomicFile.writeBytes(_file.path,
          utf8.encode(const JsonEncoder.withIndent('  ').convert(_toJson())));
    } catch (e) {
      debugPrint('config save failed: $e');
    }
    notifyListeners();
  }

  Map<String, dynamic> _toJson() => {
        'vaults': vaults.map((v) => v.toJson()).toList(),
        'primaryVaultPath': primaryVaultPath,
        'autoLockMinutes': autoLockMinutes,
        'lockOnMinimize': lockOnMinimize,
        'lockOnSystemLock': lockOnSystemLock,
        'closeAction': closeAction.name,
        'contentProtection': contentProtection,
        'clipboardClearSeconds': clipboardClearSeconds,
        'trashRetentionDays': trashRetentionDays,
        'afterImport': afterImport.name,
        'themeMode': themeMode.name,
        'themeColor': themeColor,
        'calculatorStyle': calculatorStyle,
        'unlockMethod': unlockMethod.name,
        'equalsMode': equalsMode.name,
        'panicHotkey': panicHotkey,
        'failedAttempts': failedAttempts,
        'lockedUntil': lockedUntil?.toIso8601String(),
      };

  void _fromJson(Map<String, dynamic> j) {
    vaults = ((j['vaults'] as List?) ?? [])
        .map((e) => KnownVault.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
    primaryVaultPath = j['primaryVaultPath'] as String?;
    autoLockMinutes = j['autoLockMinutes'] as int? ?? autoLockMinutes;
    lockOnMinimize = j['lockOnMinimize'] as bool? ?? lockOnMinimize;
    lockOnSystemLock = j['lockOnSystemLock'] as bool? ?? lockOnSystemLock;
    closeAction = CloseAction.values.asNameMap()[j['closeAction']] ?? closeAction;
    contentProtection = j['contentProtection'] as bool? ?? contentProtection;
    clipboardClearSeconds = j['clipboardClearSeconds'] as int? ?? clipboardClearSeconds;
    trashRetentionDays = j['trashRetentionDays'] as int? ?? trashRetentionDays;
    afterImport = OriginalsAction.values.asNameMap()[j['afterImport']] ?? afterImport;
    themeMode = ThemeMode.values.asNameMap()[j['themeMode']] ?? themeMode;
    themeColor = j['themeColor'] as String? ?? themeColor;
    calculatorStyle = j['calculatorStyle'] as String? ?? calculatorStyle;
    unlockMethod = UnlockMethod.values.asNameMap()[j['unlockMethod']] ?? unlockMethod;
    equalsMode = EqualsMode.values.asNameMap()[j['equalsMode']] ?? equalsMode;
    panicHotkey = j['panicHotkey'] as bool? ?? panicHotkey;
    failedAttempts = j['failedAttempts'] as int? ?? 0;
    lockedUntil = DateTime.tryParse(j['lockedUntil'] as String? ?? '');
  }
}
