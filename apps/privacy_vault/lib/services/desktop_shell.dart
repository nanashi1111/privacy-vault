import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hotkey_manager/hotkey_manager.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

import 'app_config.dart';
import 'platform_services.dart';
import 'session.dart';

/// OS integration bound to the session lifecycle:
/// - idle auto-lock (in-app inactivity) and sleep detection (clock jumps)
/// - lock on OS screen lock / sleep (native events on macOS & Windows)
/// - lock on minimize (optional), close → lock & hide to tray or quit
/// - system tray menu, global panic hotkey
/// - screen-capture protection while unlocked
class DesktopShell with WindowListener, TrayListener {
  DesktopShell(this.config, this.session);

  final AppConfig config;
  final VaultSession session;

  DateTime _lastActivity = DateTime.now();
  DateTime _lastTick = DateTime.now();
  Timer? _ticker;
  StreamSubscription<String>? _nativeSub;
  HotKey? _hotKey;
  bool _quitting = false;

  Future<void> init() async {
    windowManager.addListener(this);
    await windowManager.setPreventClose(true);
    HardwareKeyboard.instance.addHandler(_onKey);
    NativeBridge.instance.init();
    _nativeSub = NativeBridge.instance.systemEvents.listen((e) {
      if (config.lockOnSystemLock) {
        session.lock(e == 'sleep' ? LockReason.sleep : LockReason.systemLock);
      }
    });
    _ticker = Timer.periodic(const Duration(seconds: 5), (_) => _tick());
    session.addListener(_onSessionChanged);
    config.addListener(_applyConfig);
    await _applyConfig(); // also creates the tray unless disguised
  }

  /// Call from a top-level Listener on any pointer/keyboard event.
  void activity() => _lastActivity = DateTime.now();

  bool _onKey(KeyEvent _) {
    activity();
    return false; // observe only
  }

  void _tick() {
    final now = DateTime.now();
    // Timer doesn't fire during sleep: a big gap means the machine slept.
    final gap = now.difference(_lastTick);
    _lastTick = now;
    if (!session.isUnlocked) return;
    if (gap > const Duration(seconds: 60) && config.lockOnSystemLock) {
      session.lock(LockReason.sleep);
      return;
    }
    final mins = config.autoLockMinutes;
    if (mins > 0 && now.difference(_lastActivity) > Duration(minutes: mins)) {
      session.lock(LockReason.idle);
    }
  }

  Future<void> _onSessionChanged() async {
    _lastActivity = DateTime.now();
    await _applyDisguise();
    await _updateTrayMenu();
    await _applyContentProtection();
  }

  bool? _disguised;
  Size? _normalSize;

  /// Calculator mode while locked: the window looks and is titled like a
  /// calculator, and the tray icon is removed. Restored on unlock.
  Future<void> _applyDisguise() async {
    final disguise = !session.isUnlocked &&
        config.unlockMethod == UnlockMethod.calculator &&
        config.primary != null &&
        !config.onboarding;
    if (disguise == _disguised) return;
    _disguised = disguise;
    try {
      if (disguise) {
        _normalSize = await windowManager.getSize();
        await windowManager.setTitle('Calculator');
        await windowManager.setMinimumSize(const Size(340, 540));
        await windowManager.setSize(const Size(380, 620));
        await trayManager.destroy();
      } else {
        await windowManager.setTitle('Privacy Vault');
        await windowManager.setMinimumSize(const Size(820, 560));
        final restore = _normalSize ?? const Size(1180, 760);
        final cur = await windowManager.getSize();
        if (cur.width < 820 || cur.height < 560) await windowManager.setSize(restore);
        await _initTray();
      }
    } catch (e) {
      debugPrint('disguise failed: $e');
    }
  }

  Future<void> _applyConfig() async {
    await _applyDisguise();
    await _applyContentProtection();
    await _registerHotkey();
  }

  Future<void> _applyContentProtection() async {
    await NativeBridge.instance
        .setContentProtection(config.contentProtection && session.isUnlocked);
  }

  // ─────────────────────────────── hotkey

  Future<void> _registerHotkey() async {
    try {
      if (_hotKey != null) {
        await hotKeyManager.unregister(_hotKey!);
        _hotKey = null;
      }
      if (!config.panicHotkey) return;
      final hk = HotKey(
        key: PhysicalKeyboardKey.keyL,
        modifiers: [
          Platform.isMacOS ? HotKeyModifier.meta : HotKeyModifier.control,
          HotKeyModifier.shift,
        ],
        scope: HotKeyScope.system,
      );
      await hotKeyManager.register(hk, keyDownHandler: (_) => panicLock());
      _hotKey = hk;
    } catch (e) {
      debugPrint('hotkey registration failed: $e');
    }
  }

  static String get hotkeyLabel => Platform.isMacOS ? '⌘⇧L' : 'Ctrl+Shift+L';

  /// Lock immediately and hide the window.
  Future<void> panicLock() async {
    await session.lock(LockReason.hotkey);
    // Calculator mode has no tray icon to bring a hidden window back; the
    // calculator face is the disguise.
    if (config.unlockMethod != UnlockMethod.calculator) await windowManager.hide();
  }

  // ─────────────────────────────── tray

  Future<void> _initTray() async {
    try {
      trayManager.removeListener(this);
      trayManager.addListener(this);
      await trayManager.setIcon(
        Platform.isWindows
            ? 'assets/tray/tray.ico'
            : Platform.isMacOS
                ? 'assets/tray/tray_template.png'
                : 'assets/tray/tray.png',
        isTemplate: Platform.isMacOS,
      );
      if (!Platform.isLinux) await trayManager.setToolTip('Privacy Vault');
      await _updateTrayMenu();
    } catch (e) {
      debugPrint('tray init failed: $e');
    }
  }

  Future<void> _updateTrayMenu() async {
    try {
      await trayManager.setContextMenu(Menu(items: [
        MenuItem(key: 'show', label: 'Show Privacy Vault'),
        MenuItem(
          key: 'lock',
          label: 'Lock now   ($hotkeyLabel)',
          disabled: !session.isUnlocked,
        ),
        MenuItem.separator(),
        MenuItem(key: 'quit', label: 'Quit'),
      ]));
    } catch (e) {
      debugPrint('tray menu failed: $e');
    }
  }

  Future<void> showWindow() async {
    await windowManager.show();
    await windowManager.focus();
  }

  Future<void> quit() async {
    _quitting = true;
    await session.lock(LockReason.close);
    await dispose();
    await windowManager.setPreventClose(false);
    await windowManager.destroy();
  }

  @override
  void onTrayIconMouseDown() {
    if (Platform.isWindows) {
      showWindow();
    } else {
      trayManager.popUpContextMenu();
    }
  }

  @override
  void onTrayIconRightMouseDown() => trayManager.popUpContextMenu();

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    switch (menuItem.key) {
      case 'show':
        showWindow();
      case 'lock':
        session.lock(LockReason.manual);
      case 'quit':
        quit();
    }
  }

  // ─────────────────────────────── window events

  @override
  void onWindowClose() async {
    if (_quitting) return;
    // A calculator quits when its window closes (and there is no tray icon
    // in calculator mode to bring a hidden window back).
    if (config.closeAction == CloseAction.lockAndHide && config.unlockMethod != UnlockMethod.calculator) {
      await session.lock(LockReason.close);
      await windowManager.hide();
    } else {
      await quit();
    }
  }

  @override
  void onWindowMinimize() {
    if (config.lockOnMinimize) session.lock(LockReason.minimize);
  }

  @override
  void onWindowFocus() => activity();

  Future<void> dispose() async {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _ticker?.cancel();
    await _nativeSub?.cancel();
    windowManager.removeListener(this);
    trayManager.removeListener(this);
    session.removeListener(_onSessionChanged);
    config.removeListener(_applyConfig);
    try {
      await hotKeyManager.unregisterAll();
      await trayManager.destroy();
    } catch (_) {}
  }
}
