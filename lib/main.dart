import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:google_ads_kit/google_ads_kit.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'l10n/app_localizations.dart';
import 'screens/about_screen.dart';
import 'screens/calculator_screen.dart';
import 'screens/file_browser_screen.dart';
import 'screens/notes_screen.dart';
import 'screens/permission_screen.dart';
import 'screens/recycle_bin_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/setup_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/vault_folder_screen.dart';
import 'screens/vault_screen.dart';
import 'screens/vault_shell_screen.dart';
import 'services/crypto_service.dart';
import 'services/file_service.dart';
import 'services/intruder_service.dart';
import 'services/settings_service.dart';
import 'services/temp_file_service.dart';
import 'services/vault_path_service.dart';
import 'theme/app_theme.dart';

// ---------------------------------------------------------------------------
// Locale notifier — allows language changes to rebuild the app immediately
// ---------------------------------------------------------------------------

/// Maps the display language names (used in settings) to [Locale] objects.
const Map<String, Locale> languageToLocale = {
  '简体中文': Locale('zh', 'CN'),
  '繁體中文': Locale('zh', 'TW'),
  'English': Locale('en'),
  'Tiếng Việt': Locale('vi'),
  '日本語': Locale('ja'),
  'Español': Locale('es'),
  'العربية': Locale('ar'),
  'Русский': Locale('ru'),
  'Português': Locale('pt'),
  'Français': Locale('fr'),
  '한국어': Locale('ko'),
  'Deutsch': Locale('de'),
  'Italiano': Locale('it'),
  'ภาษาไทย': Locale('th'),
  'हिन्दी': Locale('hi'),
};

/// Global notifier so any part of the app can trigger a locale rebuild.
final ValueNotifier<Locale?> localeNotifier = ValueNotifier<Locale?>(null);

/// Global notifier for theme color changes.
final ValueNotifier<String> themeColorNotifier = ValueNotifier<String>('Teal');

/// Global notifier for dark/light mode changes.
final ValueNotifier<bool> isDarkModeNotifier = ValueNotifier<bool>(true);

/// Whether the app is currently in fake vault mode (decoy vault shown).
final ValueNotifier<bool> isFakeVaultMode = ValueNotifier<bool>(false);

/// Whether the vault is currently visible (unlocked or fake vault).
final ValueNotifier<bool> isVaultVisible = ValueNotifier<bool>(false);

/// Resolve the stored language setting to a [Locale] (null = system default).
Locale? resolveLocale() {
  final lang = SettingsService.getString('language');
  if (lang == 'Auto') return null;
  return languageToLocale[lang];
}

// ---------------------------------------------------------------------------
// App entry point
// ---------------------------------------------------------------------------
/// Global navigator key shared between GoRouter and the ad manager.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await VaultPathService.migrateIfNeeded();
  await FileService.init();
  await SettingsService.init();
  // Unconditionally remove any decrypted temp files left by a previous run
  // (crash, kill, or on_exit cleanup that never got to run).
  await TempFileService.purgeAll();
  // Replace a legacy plaintext fake-vault PIN with a salted hash.
  unawaited(CryptoService.migrateFakePinIfNeeded());
  localeNotifier.value = resolveLocale();
  themeColorNotifier.value = SettingsService.getString('themeColor');
  isDarkModeNotifier.value = SettingsService.getBool('isDarkMode');
  AppTheme.setCurrentTheme(themeColorNotifier.value);
  AppTheme.setDarkMode(isDarkModeNotifier.value);
  AppTheme.setLocale(localeNotifier.value?.languageCode ?? 'en');

  runApp(const BebuApp());
}

// ---------------------------------------------------------------------------
// Root app widget — owns lifecycle observer + lock overlay
// ---------------------------------------------------------------------------

/// First-launch flow:
///   1. Calculator in setup mode → user sets 4–8 digit password
///   2. SetupScreen: permission dialog → welcome → recovery question
///   3. Navigate to vault
///
/// Normal flow:
///   App launch  → calculator overlay (locked)
///   Correct PIN → check permissions → hide overlay → vault visible
///   Home button → paused → overlay visible (locked)
///   App resumed → overlay still visible → user re-enters PIN
///   Correct PIN → hide overlay → previous vault screen visible
class BebuApp extends StatefulWidget {
  const BebuApp({super.key});

  @override
  State<BebuApp> createState() => _BebuAppState();
}

/// Overlay phase for the app state machine.
enum _OverlayPhase {
  /// Splash screen shown on app start
  splash,

  /// First-launch: calculator in setup mode (password creation)
  setupCalculator,

  /// First-launch: post-password setup (permissions, welcome, recovery)
  setupFlow,

  /// Normal locked state: calculator overlay
  locked,

  /// Unlocked: vault is visible
  unlocked,

  /// Fake vault: show empty vault when fake PIN is entered
  fakeVault,
}

class _BebuAppState extends State<BebuApp> with WidgetsBindingObserver {
  late _OverlayPhase _phase;

  /// The password set during the calculator setup step, passed to SetupScreen.
  String _setupPassword = '';

  late final GoRouter _router = _buildRouter();

  // Sensor subscriptions for shake/flip detection
  StreamSubscription<AccelerometerEvent>? _accelSub;
  DateTime _lastShakeTime = DateTime(2000);
  static const double _shakeThreshold = 25.0;

  // ── Lifecycle ────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    localeNotifier.addListener(_onLocaleChanged);
    themeColorNotifier.addListener(_onThemeChanged);
    isDarkModeNotifier.addListener(_onDarkModeChanged);
    _startSensorListening();

    _phase = _OverlayPhase.splash;
  }

  @override
  void dispose() {
    localeNotifier.removeListener(_onLocaleChanged);
    themeColorNotifier.removeListener(_onThemeChanged);
    isDarkModeNotifier.removeListener(_onDarkModeChanged);
    _accelSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  void _onLocaleChanged() {
    if (mounted) setState(() {});
  }

  void _onThemeChanged() {
    AppTheme.setCurrentTheme(themeColorNotifier.value);
    if (mounted) setState(() {});
  }

  void _onDarkModeChanged() {
    AppTheme.setDarkMode(isDarkModeNotifier.value);
    if (mounted) setState(() {});
  }

  // ── Sensor-based features (shake to close, flip to close) ────────────

  void _startSensorListening() {
    _accelSub = accelerometerEventStream(
      samplingPeriod: const Duration(milliseconds: 200),
    ).listen(_onAccelerometerEvent);
  }

  void _onAccelerometerEvent(AccelerometerEvent event) {
    if (_phase != _OverlayPhase.unlocked && _phase != _OverlayPhase.fakeVault)
      return;

    // Shake detection
    if (SettingsService.getBool('shakeClose')) {
      final magnitude = math.sqrt(
        event.x * event.x + event.y * event.y + event.z * event.z,
      );
      if (magnitude > _shakeThreshold) {
        final now = DateTime.now();
        if (now.difference(_lastShakeTime).inMilliseconds > 1000) {
          _lastShakeTime = now;
          _sensorLock();
        }
      }
    }

    // Flip (screen-down) detection: z-axis strongly negative means face-down
    if (SettingsService.getBool('screenDownToClose')) {
      if (event.z < -8.0) {
        _sensorLock();
      }
    }
  }

  void _sensorLock() {
    if (!mounted) return;
    if (_phase != _OverlayPhase.unlocked && _phase != _OverlayPhase.fakeVault)
      return;
    isFakeVaultMode.value = false;
    isVaultVisible.value = false;
    setState(() => _phase = _OverlayPhase.locked);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Lock on background / hidden — but NOT during setup flow.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (_phase == _OverlayPhase.unlocked ||
          _phase == _OverlayPhase.fakeVault) {
        // Don't lock while on the permission screen — the user may be
        // in system Settings granting permissions and will come back.
        if (_currentLocation() == '/permissions') return;

        isFakeVaultMode.value = false;
        final action = SettingsService.getString('screenOffAction');
        if (action == 'No Action') {
          // Do nothing — keep the vault open
          return;
        }
        // Both 'Lock Again' and 'Go to Home Screen' lock the vault
        isVaultVisible.value = false;
        setState(() => _phase = _OverlayPhase.locked);
        if (action == 'Go to Home Screen') {
          _router.go('/vault');
        }

        // Handle temp file deletion on lock
        final tempDeletion = SettingsService.getString('tempFileDeletion');
        if (tempDeletion == 'on_lock') {
          _cleanupTempFiles(onLock: true);
        }
      }
    }

    // Handle temp file deletion on app exit
    if (state == AppLifecycleState.detached) {
      final tempDeletion = SettingsService.getString('tempFileDeletion');
      if (tempDeletion == 'on_exit') {
        _cleanupTempFiles();
      }
    }
  }

  Future<void> _cleanupTempFiles({bool onLock = false}) async {
    if (onLock) {
      await TempFileService.purgeOnLock();
    } else {
      await TempFileService.purgeAll();
    }
    try {
      final vaultDir = await VaultPathService.getVaultDir();
      final tempVaultDir = Directory('${vaultDir.path}/temp');
      if (await tempVaultDir.exists()) {
        await tempVaultDir.delete(recursive: true);
      }
      imageCache.clear();
      imageCache.clearLiveImages();
    } catch (_) {}
  }

  // ── Callbacks ──────────────────────────────────────────────────────────

  /// Called when the splash screen animation finishes and any launch ad
  /// has been dismissed.
  void _onSplashComplete() {
    if (!mounted) return;
    final isSetupDone = SettingsService.getBool('isSetupComplete');
    setState(() {
      _phase = isSetupDone ? _OverlayPhase.locked : _OverlayPhase.setupCalculator;
    });
  }

  /// Called by CalculatorScreen in setup mode after password is confirmed.
  Future<void> _onPasswordSet(String password) async {
    if (!mounted) return;

    // Before entering setup flow, reload services in case this is a reinstall
    // and the vault already exists on external storage.
    final hasPerms = await PermissionScreen.hasAllPermissions();
    if (hasPerms) {
      await VaultPathService.migrateIfNeeded();
      await FileService.init(force: true);
      await SettingsService.init(force: true);

      // If setup is already complete, this is a reinstall — skip setup,
      // unlock with the password and go straight to vault.
      if (SettingsService.getBool('isSetupComplete')) {
        if (await CryptoService.unlock(password)) {
          if (!mounted) return;
          _router.go('/vault');
          isVaultVisible.value = true;
          setState(() => _phase = _OverlayPhase.unlocked);
          return;
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _setupPassword = password;
      _phase = _OverlayPhase.setupFlow;
    });
  }

  /// Called by SetupScreen when the entire setup flow is complete.
  Future<void> _onSetupComplete() async {
    if (!mounted) return;
    // Re-init services so they pick up data from external storage
    await VaultPathService.migrateIfNeeded();
    await FileService.init(force: true);
    await SettingsService.init(force: true);
    if (!mounted) return;
    _router.go('/vault');
    isVaultVisible.value = true;
    setState(() => _phase = _OverlayPhase.unlocked);
  }

  /// Called when the fake vault PIN is entered.
  void _onFakeUnlock() {
    if (!mounted) return;
    isFakeVaultMode.value = true;
    isVaultVisible.value = true;
    _router.go('/vault');
    setState(() => _phase = _OverlayPhase.fakeVault);
  }

  /// Called by CalculatorScreen in normal mode after correct PIN.
  Future<void> _onUnlock() async {
    isFakeVaultMode.value = false;

    // Re-init services in case they were loaded before permission was granted
    // (e.g. after reinstall, external storage has data but it couldn't be read
    // at startup because MANAGE_EXTERNAL_STORAGE wasn't granted yet).
    final hasPerms = await PermissionScreen.hasAllPermissions();
    if (hasPerms) {
      await VaultPathService.migrateIfNeeded();
      await FileService.init(force: true);
      await SettingsService.init(force: true);
    }

    // If setup hasn't finished, resume the setup flow (permission → welcome → recovery)
    final isSetupDone = SettingsService.getBool('isSetupComplete');
    if (!isSetupDone) {
      if (mounted) {
        setState(() => _phase = _OverlayPhase.setupFlow);
      }
      return;
    }

    if (hasPerms) {
      final loc = _currentLocation();
      if (loc == '/permissions') {
        _router.go('/vault');
      }
    } else {
      _router.go('/permissions');
    }

    if (mounted) {
      isVaultVisible.value = true;
      setState(() => _phase = _OverlayPhase.unlocked);
    }

    // Enable interstitial ads once the vault is accessible.
    AutoInterstitialManager.instance.activate();

    // Show break-in alerts if any
    _showBreakInAlerts();
  }

  Future<void> _showBreakInAlerts() async {
    if (!SettingsService.getBool('breakInAlert')) return;
    final alerts = await IntruderService.getAndClearBreakInAlerts();
    if (alerts.isEmpty || !mounted) return;

    // Use a post-frame callback to ensure the context is ready
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = context;

      final l = AppLocalizations.of(ctx);
      showDialog(
        context: ctx,
        builder: (dialogCtx) => AlertDialog(
          backgroundColor: AppTheme.surfaceContainerHigh,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: AppTheme.error,
                size: 24,
              ),
              const SizedBox(width: 10),
              Text(
                l.breakInAlert,
                style: TextStyle(
                  color: AppTheme.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          content: Text(
            '${l.failedUnlockAttempts(alerts.length)}\n\n'
            '${l.lastAttempt}: ${_formatAlertTime(alerts.last)}',
            style: TextStyle(
              color: AppTheme.onSurfaceVariant,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: Text(
                l.ok,
                style: TextStyle(
                  color: AppTheme.primaryFor(themeColorNotifier.value),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  String _formatAlertTime(DateTime dt) {
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final amPm = dt.hour < 12 ? 'AM' : 'PM';
    final min = dt.minute.toString().padLeft(2, '0');
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year} $hour:$min $amPm';
  }

  String _currentLocation() {
    try {
      return _router.routeInformationProvider.value.uri.path;
    } catch (_) {
      return '/vault';
    }
  }

  // ── Router ──────────────────────────────────────────────────────────

  GoRouter _buildRouter() {
    return GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: '/vault',
      observers: [AutoInterstitialObserver()],
      routes: <RouteBase>[
        // Permission gate
        GoRoute(
          path: '/permissions',
          builder: (context, state) => const PermissionScreen(),
        ),

        // Vault section — wrapped in StatefulShellRoute with shared drawer
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return VaultShellScreen(navigationShell: navigationShell);
          },
          branches: [
            // Tab 0: Vault
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/vault',
                  builder: (context, state) => const VaultScreen(),
                  routes: [
                    GoRoute(
                      path: 'file-browser',
                      builder: (context, state) {
                        final extra = state.extra as Map<String, String?>?;
                        return FileBrowserScreen(
                          preSelectedFolder: extra?['folder'],
                          filterType: extra?['filter'],
                        );
                      },
                    ),
                    GoRoute(
                      path: 'folder/:name',
                      builder: (context, state) {
                        final name = state.pathParameters['name']!;
                        final color = AppTheme.primaryContainer;
                        return VaultFolderScreen(
                          folderName: name,
                          folderColor: color,
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
            // Tab 1: Notes
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/notes',
                  builder: (context, state) => const NotesScreen(),
                ),
              ],
            ),
            // Tab 2: Recycle Bin
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/recycle',
                  builder: (context, state) => const RecycleBinScreen(),
                ),
              ],
            ),
          ],
        ),

        // Settings & About — pushed on top (no drawer shell)
        GoRoute(
          path: '/settings',
          builder: (context, state) => const SettingsScreen(),
        ),
        GoRoute(
          path: '/about',
          builder: (context, state) => const AboutScreen(),
        ),
      ],
    );
  }

  // ── Build ───────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'CalcSafe',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkThemeFor(themeColorNotifier.value),
      routerConfig: _router,
      locale: localeNotifier.value,
      supportedLocales: const [
        Locale('en'),
        Locale('zh', 'CN'),
        Locale('zh', 'TW'),
        Locale('vi'),
        Locale('ja'),
        Locale('es'),
        Locale('ar'),
        Locale('ru'),
        Locale('pt'),
        Locale('fr'),
        Locale('ko'),
        Locale('de'),
        Locale('it'),
        Locale('th'),
        Locale('hi'),
      ],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        Widget? overlay;
        if (_phase == _OverlayPhase.splash) {
          overlay = KeyedSubtree(
            key: const ValueKey('phase_splash'),
            child: SplashScreen(onComplete: _onSplashComplete),
          );
        } else if (_phase == _OverlayPhase.setupCalculator) {
          overlay = KeyedSubtree(
            key: const ValueKey('phase_setupCalculator'),
            child: CalculatorScreen(
              key: const ValueKey('setup_calculator'),
              setupMode: true,
              onPasswordSet: _onPasswordSet,
            ),
          );
        } else if (_phase == _OverlayPhase.setupFlow) {
          // Wrap in a Navigator so that showModalBottomSheet / showDialog
          // work inside the SetupScreen (they require a Navigator ancestor).
          overlay = KeyedSubtree(
            key: const ValueKey('phase_setupFlow'),
            child: Navigator(
              key: const ValueKey('setup_navigator'),
              onGenerateRoute: (_) => MaterialPageRoute(
                builder: (_) => SetupScreen(
                  key: ValueKey('setup_${_setupPassword}'),
                  password: _setupPassword,
                  onSetupComplete: _onSetupComplete,
                  onCancel: () {
                    isVaultVisible.value = false;
                    setState(() => _phase = _OverlayPhase.locked);
                  },
                ),
              ),
            ),
          );
        } else if (_phase == _OverlayPhase.locked) {
          overlay = KeyedSubtree(
            key: const ValueKey('phase_locked'),
            child: CalculatorScreen(
              key: const ValueKey('locked_calculator'),
              onUnlock: _onUnlock,
              onFakeUnlock: _onFakeUnlock,
            ),
          );
        }

        return Stack(
          children: [
            if (child != null) child,
            if (overlay != null) Positioned.fill(child: overlay),
          ],
        );
      },
    );
  }
}
