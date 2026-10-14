import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:privacy_vault/services/app_config.dart';
import 'package:privacy_vault/services/desktop_shell.dart';
import 'package:privacy_vault/services/session.dart';
import 'package:privacy_vault/ui/app.dart';
import 'package:privacy_vault/ui/screens/calculator_screen.dart';
import 'package:privacy_vault/ui/screens/home_screen.dart';
import 'package:privacy_vault/ui/screens/settings_screen.dart';
import 'package:privacy_vault/ui/theme.dart';
import 'package:vault_core/vault_core.dart';

void main() {
  late Directory tmp;
  late AppConfig config;
  late VaultSession session;

  setUp(() async {
    tmp = Directory.systemTemp.createTempSync('pvui');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'), (call) async => tmp.path);
    config = AppConfig.inDirectory(tmp);
  });
  tearDown(() async {
    await session.lock();
    await Future<void>.delayed(Duration.zero);
    tmp.deleteSync(recursive: true);
  });

  Widget host(Widget child) => AppScope(
        config: config,
        session: session,
        shell: DesktopShell(config, session),
        child: MaterialApp(theme: buildTheme(Brightness.dark), home: child),
      );

  for (final method in UnlockMethod.values) {
    testWidgets('settings renders without overflow (${method.name})', (tester) async {
      tester.view.physicalSize = const Size(1180, 900);
      tester.view.devicePixelRatio = 1;
      session = VaultSession(config);
      await tester.runAsync(() async {
        final c = await Vault.create(p.join(tmp.path, 'v'), 'pw-123456',
            passwordKdf: KdfParams.testing, recoveryKdf: KdfParams.testing);
        await session.adopt(c.vault, 'Personal');
      });
      config.unlockMethod = method;
      await tester.pumpWidget(host(const SettingsScreen()));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Login method'.toUpperCase()), findsOneWidget);
      expect(find.text('Calculator'), findsWidgets);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Change PIN'), method == UnlockMethod.calculator ? findsOneWidget : findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('calculator evaluates and never unlocks on a normal calculation', (tester) async {
    tester.view.physicalSize = const Size(380, 620);
    tester.view.devicePixelRatio = 1;
    session = VaultSession(config);
    await tester.pumpWidget(host(CalculatorScreen(onShowPassword: () {})));
    for (final k in ['1', '2', '÷', '4', '=']) {
      await tester.tap(find.text(k).first);
      await tester.pump();
    }
    expect(find.text('3'), findsWidgets);
    expect(session.isUnlocked, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keyboard shortcuts reach the home screen without clicking first', (tester) async {
    tester.view.physicalSize = const Size(1180, 800);
    tester.view.devicePixelRatio = 1;
    session = VaultSession(config);
    await tester.runAsync(() async {
      final c = await Vault.create(p.join(tmp.path, 'v'), 'pw-123456',
          passwordKdf: KdfParams.testing, recoveryKdf: KdfParams.testing);
      await c.vault.importBytes('a.txt', Uint8List.fromList([1, 2, 3]));
      await c.vault.importBytes('b.txt', Uint8List.fromList([4, 5, 6]));
      await session.adopt(c.vault, 'Personal');
    });
    await tester.pumpWidget(host(const HomeScreen()));
    await tester.pump(const Duration(milliseconds: 100));
    // Select all with Ctrl/Cmd+A straight after unlock.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(find.textContaining('2 selected'), findsOneWidget);
    // Ctrl/Cmd+, opens Settings.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.comma);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home does not overflow at calculator window size (unlock transition)', (tester) async {
    tester.view.physicalSize = const Size(380, 620);
    tester.view.devicePixelRatio = 1;
    session = VaultSession(config);
    await tester.runAsync(() async {
      final c = await Vault.create(p.join(tmp.path, 'v'), 'pw-123456',
          passwordKdf: KdfParams.testing, recoveryKdf: KdfParams.testing);
      await session.adopt(c.vault, 'Personal');
    });
    await tester.pumpWidget(host(const HomeScreen()));
    await tester.pump();
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = const Size(1180, 760);
    await tester.pump();
    expect(find.text('All files'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
