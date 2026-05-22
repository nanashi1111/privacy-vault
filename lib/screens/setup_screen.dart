import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../l10n/app_localizations.dart';
import '../services/crypto_service.dart';
import '../services/file_service.dart';
import '../services/settings_service.dart';
import '../services/vault_path_service.dart';
import '../theme/app_theme.dart';

/// Post-password setup flow shown after the user creates their password
/// on first launch.
///
/// Flow:
/// 1. App-icon screen + inline permission dialog
/// 2. Welcome screen ("Tap Next to continue")
/// 3. Recovery question screen
/// 4. Done → calls [onSetupComplete]
class SetupScreen extends StatefulWidget {
  final String password;
  final VoidCallback onSetupComplete;

  /// Called when the user cancels the permission dialog.
  /// The app should go back to the calculator setup screen.
  final VoidCallback? onCancel;

  const SetupScreen({
    super.key,
    required this.password,
    required this.onSetupComplete,
    this.onCancel,
  });

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

enum _Phase { permission, welcome, recoveryQuestion }

class _SetupScreenState extends State<SetupScreen> with WidgetsBindingObserver {
  _Phase _phase = _Phase.permission;
  bool _vaultReady = false;
  bool _showPermDialog = false; // show permission dialog on top of icon screen
  bool _requesting = false;

  // Recovery — English keys stored in settings, localized text for display
  static const _questionKeys = [
    "Where's my birthplace?",
    "What is my pet's name?",
    "What is my mother's maiden name?",
    "What was my first school?",
    "What is my favorite movie?",
    "What city was I born in?",
  ];

  List<String> _localizedQuestions(AppLocalizations l) => [
    l.whereIsBirthplace,
    l.whatIsPetName,
    l.whatIsMotherMaidenName,
    l.whatWasFirstSchool,
    l.whatIsFavoriteMovie,
    l.whatCityBornIn,
  ];

  String _displayQuestion(AppLocalizations l, String key) {
    final idx = _questionKeys.indexOf(key);
    if (idx >= 0) return _localizedQuestions(l)[idx];
    return key;
  }

  String? _selectedQuestion;
  final _answerController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Show permission dialog after a 1-second delay.
    // _initVault is called AFTER permission is granted (in _checkPermission
    // and _onPermissionGrant) to ensure we can read existing vault data
    // from external storage before deciding whether to create a new key.
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted && _phase == _Phase.permission) {
        setState(() => _showPermDialog = true);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _answerController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _phase == _Phase.permission) {
      _checkPermission();
    }
  }

  Future<void> _initVault() async {
    // Reload services now that storage permission is granted, so we can
    // detect an existing vault from a previous install.
    await VaultPathService.migrateIfNeeded();
    await FileService.init(force: true);
    await SettingsService.init(force: true);

    if (!CryptoService.isUnlocked) {
      // Check if there's already a master key on disk (e.g. reinstall scenario).
      // If so, unlock with the password instead of generating a new key.
      final existingKey = SettingsService.getString('encryptedMasterKey');
      if (existingKey.isNotEmpty) {
        // Never replace an existing master key — that would make every
        // existing encrypted file unreadable.
        await CryptoService.unlock(widget.password);
      } else {
        try {
          await CryptoService.setupNewVault(widget.password);
        } catch (e) {
          // e.g. settings.json unreadable: don't create a key we can't
          // persist. Setup can't finish until this is resolved.
          debugPrint('SetupScreen: setupNewVault failed: $e');
        }
      }
    }
    if (mounted) _vaultReady = true;
  }

  // ── Permission ─────────────────────────────────────────────────────────

  Future<void> _checkPermission() async {
    if (Platform.isIOS) {
      if (!_vaultReady) await _initVault();
      if (mounted) setState(() => _phase = _Phase.welcome);
      return;
    }

    final storage = await Permission.storage.status;
    final manageStorage = await Permission.manageExternalStorage.status;
    final camera = await Permission.camera.status;
    if ((storage.isGranted || manageStorage.isGranted) && camera.isGranted) {
      if (!_vaultReady) await _initVault();
      if (mounted) {
        // If existing vault was found, skip setup entirely
        if (SettingsService.getBool('isSetupComplete')) {
          widget.onSetupComplete();
          return;
        }
        setState(() => _phase = _Phase.welcome);
      }
    }
  }

  Future<void> _onPermissionGrant() async {
    if (Platform.isIOS) {
      if (!_vaultReady) await _initVault();
      if (mounted) setState(() => _phase = _Phase.welcome);
      return;
    }

    setState(() => _requesting = true);

    final statuses = await [
      Permission.storage,
      Permission.camera,
      Permission.manageExternalStorage,
    ].request();

    if (!mounted) return;
    setState(() => _requesting = false);

    final storageGranted = (statuses[Permission.storage]?.isGranted ?? false) ||
        (statuses[Permission.manageExternalStorage]?.isGranted ?? false);
    final cameraGranted = statuses[Permission.camera]?.isGranted ?? false;

    if (storageGranted && cameraGranted) {
      if (!_vaultReady) await _initVault();
      if (mounted) {
        // If existing vault was found, skip setup entirely
        if (SettingsService.getBool('isSetupComplete')) {
          widget.onSetupComplete();
          return;
        }
        setState(() => _phase = _Phase.welcome);
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text(AppLocalizations.of(context).somePermissionsNotGranted),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _onPermissionCancel() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).pleaseGrantPermission),
        behavior: SnackBarBehavior.floating,
      ),
    );
    // Go back to the calculator screen
    widget.onCancel?.call();
  }

  // ── Question picker ─────────────────────────────────────────────────────

  void _showQuestionPicker(AppLocalizations l) {
    final currentKey = _selectedQuestion ?? _questionKeys.first;
    final localized = _localizedQuestions(l);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Material(
        color: AppTheme.surfaceContainerHigh,
        child: ListView(
          shrinkWrap: true,
          children: List.generate(_questionKeys.length, (i) {
            final key = _questionKeys[i];
            return ListTile(
              title: Text(localized[i],
                  style: AppTheme.appFont(
                      color: AppTheme.onSurface, fontSize: 14)),
              trailing: currentKey == key
                  ? Icon(Icons.check, color: AppTheme.primary, size: 20)
                  : null,
              onTap: () {
                setState(() => _selectedQuestion = key);
                Navigator.pop(ctx);
              },
            );
          }),
        ),
      ),
    );
  }

  // ── Finish ─────────────────────────────────────────────────────────────

  Future<void> _finishSetup() async {
    final answer = _answerController.text.trim();

    final l = AppLocalizations.of(context);
    if (answer.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(l.pleaseEnterRecoveryAnswer)),
      );
      return;
    }

    // The answer is never stored: it wraps a recovery copy of the master
    // key (Argon2id), which requires the vault to be unlocked.
    try {
      await CryptoService.setRecoveryAnswer(answer);
    } catch (e) {
      debugPrint('SetupScreen: could not set recovery answer: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.currentPinIncorrect)),
      );
      return;
    }
    await SettingsService.set('recoveryQuestion', _selectedQuestion ?? _questionKeys.first);
    await SettingsService.set('isSetupComplete', true);

    widget.onSetupComplete();
  }

  // ── Build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    switch (_phase) {
      case _Phase.permission:
        return _buildAppIconWithPermission();
      case _Phase.welcome:
        return _buildWelcomeScreen();
      case _Phase.recoveryQuestion:
        return _buildRecoveryQuestionScreen();
    }
  }

  // ── Phase 1: App icon + inline permission dialog ───────────────────────

  Widget _buildAppIconWithPermission() {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: Stack(
        children: [
          // App icon centered
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withAlpha(30),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Icon(Icons.calculate_outlined,
                      color: AppTheme.primary, size: 52),
                ),
                const SizedBox(height: 24),
                Text(
                  l.calculatorVault,
                  style: AppTheme.appFont(
                    color: AppTheme.onSurface,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          // Inline permission dialog on top
          if (_showPermDialog)
            GestureDetector(
              onTap: () {}, // absorb taps on barrier
              child: Container(
                color: Colors.black54,
                child: Center(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 32),
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.security,
                                color: AppTheme.primary, size: 24),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                l.permissionRequired,
                                style: AppTheme.appFont(
                                  color: AppTheme.onSurface,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          l.storagePermissionMsg,
                          style: AppTheme.appFont(
                            color: AppTheme.onSurfaceVariant,
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed:
                                  _requesting ? null : _onPermissionCancel,
                              child: Text(l.cancel,
                                  style: AppTheme.appFont(
                                      color: AppTheme.onSurfaceVariant)),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed:
                                  _requesting ? null : _onPermissionGrant,
                              child: _requesting
                                  ? SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppTheme.primary,
                                      ),
                                    )
                                  : Text(l.grant,
                                      style: AppTheme.appFont(
                                          color: AppTheme.primary,
                                          fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Phase 2: Welcome ───────────────────────────────────────────────────

  Widget _buildWelcomeScreen() {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            children: [
              const Spacer(flex: 2),
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: AppTheme.primary.withAlpha(30),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.lock_outline,
                    color: AppTheme.primary, size: 48),
              ),
              const SizedBox(height: 32),
              Text(
                l.welcome,
                style: AppTheme.appFont(
                  color: AppTheme.onSurface,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l.setupPasswordDesc,
                style: AppTheme.appFont(
                  color: AppTheme.onSurfaceVariant,
                  fontSize: 15,
                  height: 1.6,
                ),
                textAlign: TextAlign.center,
              ),
              const Spacer(flex: 3),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () =>
                      setState(() => _phase = _Phase.recoveryQuestion),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: AppTheme.surface,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(l.next,
                      style: AppTheme.appFont(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  // ── Phase 3: Recovery question ─────────────────────────────────────────

  Widget _buildRecoveryQuestionScreen() {
    final l = AppLocalizations.of(context);
    final currentKey = _selectedQuestion ?? _questionKeys.first;
    final currentQuestion = _displayQuestion(l, currentKey);
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        backgroundColor: AppTheme.surface,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.onSurface),
          onPressed: () => setState(() => _phase = _Phase.welcome),
        ),
        title: Text(
          l.recoveryQuestionTitle,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.securityQuestionChooseDesc,
              style: AppTheme.appFont(
                color: AppTheme.onSurfaceVariant,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            Text(l.question,
                style: AppTheme.appFont(
                    color: AppTheme.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            InkWell(
              onTap: () => _showQuestionPicker(l),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        currentQuestion,
                        style: AppTheme.appFont(
                            color: AppTheme.onSurface, fontSize: 14),
                      ),
                    ),
                    Icon(Icons.arrow_drop_down,
                        color: AppTheme.onSurfaceVariant),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(l.yourAnswer,
                style: AppTheme.appFont(
                    color: AppTheme.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _answerController,
              style: AppTheme.appFont(color: AppTheme.onSurface, fontSize: 15),
              decoration: InputDecoration(
                hintText: l.typeYourAnswer,
                hintStyle: AppTheme.appFont(
                    color: AppTheme.onSurfaceVariant.withAlpha(80)),
                filled: true,
                fillColor: AppTheme.surfaceContainerHighest,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l.securityQuestionHelpText,
              style: AppTheme.appFont(
                color: AppTheme.onSurfaceVariant,
                fontSize: 12,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () {
                  if (_answerController.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text(l.pleaseEnterAnswer)),
                    );
                    return;
                  }
                  _finishSetup();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: AppTheme.surface,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(l.confirm,
                    style: AppTheme.appFont(
                        fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

}
