import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/app_config.dart';
import '../services/desktop_shell.dart';
import '../services/session.dart';
import 'screens/calculator_screen.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/unlock_screen.dart';
import 'theme.dart';

/// Gives every widget access to the app services.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.config,
    required this.session,
    required this.shell,
    required super.child,
  });

  final AppConfig config;
  final VaultSession session;
  final DesktopShell shell;

  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope old) => false;
}

class PrivacyVaultApp extends StatelessWidget {
  const PrivacyVaultApp({
    super.key,
    required this.config,
    required this.session,
    required this.shell,
  });

  final AppConfig config;
  final VaultSession session;
  final DesktopShell shell;

  static final navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return AppScope(
      config: config,
      session: session,
      shell: shell,
      child: ListenableBuilder(
        listenable: config,
        builder: (context, _) => MaterialApp(
          title: 'Privacy Vault',
          debugShowCheckedModeBanner: false,
          navigatorKey: navigatorKey,
          theme: buildTheme(Brightness.light, themeColor: config.themeColor),
          darkTheme: buildTheme(Brightness.dark, themeColor: config.themeColor),
          themeMode: config.themeMode,
          builder: (context, child) => Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) => shell.activity(),
            onPointerHover: (_) => shell.activity(),
            onPointerSignal: (_) => shell.activity(),
            child: child!,
          ),
          home: const _Root(),
        ),
      ),
    );
  }
}

/// Picks onboarding / unlock / vault based on state. Locking pops every
/// route so no decrypted content stays on screen.
class _Root extends StatefulWidget {
  const _Root();

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  bool _wasUnlocked = false;

  /// Calculator mode: CLR long-press reveals the password/recovery screen.
  bool _passwordFallback = false;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([scope.session, scope.config]),
      builder: (context, _) {
        final unlocked = scope.session.isUnlocked;
        if (unlocked) _passwordFallback = false;
        if (_wasUnlocked && !unlocked) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            PrivacyVaultApp.navigatorKey.currentState?.popUntil((r) => r.isFirst);
          });
        }
        _wasUnlocked = unlocked;
        final Widget page;
        if (unlocked) {
          page = const HomeScreen();
        } else if (scope.config.primary == null || scope.config.onboarding) {
          page = const OnboardingScreen();
        } else if (scope.config.unlockMethod == UnlockMethod.calculator && !_passwordFallback) {
          page = CalculatorScreen(onShowPassword: () => setState(() => _passwordFallback = true));
        } else {
          page = UnlockScreen(
            onBackToCalculator: scope.config.unlockMethod == UnlockMethod.calculator
                ? () => setState(() => _passwordFallback = false)
                : null,
          );
        }
        return CallbackShortcuts(
          bindings: {
            SingleActivator(LogicalKeyboardKey.keyL, meta: true):
                () => scope.session.lock(LockReason.manual),
            SingleActivator(LogicalKeyboardKey.keyL, control: true):
                () => scope.session.lock(LockReason.manual),
          },
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: KeyedSubtree(key: ValueKey(page.runtimeType), child: page),
          ),
        );
      },
    );
  }
}
