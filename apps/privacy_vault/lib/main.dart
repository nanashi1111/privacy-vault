import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hotkey_manager/hotkey_manager.dart';
import 'package:media_kit/media_kit.dart';
import 'package:window_manager/window_manager.dart';

import 'dev/playback_self_test.dart';
import 'services/app_config.dart';
import 'services/desktop_shell.dart';
import 'services/platform_services.dart';
import 'services/session.dart';
import 'ui/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();

  final selfTest = Platform.environment['PV_SELFTEST_CLIPS'];
  if (kDebugMode && selfTest != null) {
    final files = (FileSystemEntity.isDirectorySync(selfTest)
            ? Directory(selfTest).listSync().whereType<File>().map((f) => f.path).toList()
            : selfTest.split(Platform.isWindows ? ';' : ':'))
      ..sort();
    runApp(PlaybackSelfTestApp(files: files));
    return;
  }
  await windowManager.ensureInitialized();
  await hotKeyManager.unregisterAll();

  // Leftovers from a crash or force-quit must not survive a restart.
  await PlainTemp.wipe();

  final config = await AppConfig.load();
  final session = VaultSession(config);
  final shell = DesktopShell(config, session);

  const options = WindowOptions(
    size: Size(1180, 760),
    minimumSize: Size(820, 560),
    center: true,
    title: 'Privacy Vault',
    titleBarStyle: TitleBarStyle.normal,
  );
  await windowManager.waitUntilReadyToShow(options, () async {
    await windowManager.show();
    await windowManager.focus();
  });
  await shell.init();

  runApp(PrivacyVaultApp(config: config, session: session, shell: shell));
}
