import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:local_auth/local_auth.dart';

import '../l10n/app_localizations.dart';
import '../services/crypto_service.dart';
import '../services/intruder_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import 'settings/disguise_icon_screen.dart' show CalcStyle;

class CalculatorScreen extends StatefulWidget {
  /// When set, the calculator is used as a lock overlay. After the correct
  /// PIN is entered, [onUnlock] is called instead of navigating via the router.
  final VoidCallback? onUnlock;

  /// Called when the fake vault PIN is entered.
  final VoidCallback? onFakeUnlock;

  /// When true, the calculator enters password-creation mode:
  /// - Operators are disabled (snackbar error if pressed)
  /// - An inline dialog prompts the user to set a 4–8 digit password
  /// - After set + confirm, [onPasswordSet] is called with the password
  final bool setupMode;

  /// Called with the confirmed password when [setupMode] is true.
  final void Function(String password)? onPasswordSet;

  const CalculatorScreen({
    super.key,
    this.onUnlock,
    this.onFakeUnlock,
    this.setupMode = false,
    this.onPasswordSet,
  });

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

// Setup sub-states
enum _SetupStep { enterPassword, confirmPassword }

/// Which inline dialog to show (rendered inside the calculator's own tree
/// so it appears ON TOP of the overlay, not behind it).
enum _InlineDialog {
  none,
  setPassword, confirmPassword, mismatch, lengthError,
  recoveryQuestion, recoveryNoQuestion, recoveryWrongAnswer,
  setNewPassword, recoveryPasswordLengthError, recoveryPasswordMismatch,
  recoverySuccess, passwordSetupSuccess,
}

class _CalculatorScreenState extends State<CalculatorScreen>
    with TickerProviderStateMixin {
  String _expression = '';
  String _result = '';

  late final AnimationController _cursorController;

  // ── Scientific panel state ────────────────────────────────────────────
  bool _showScientificPanel = false;
  int _scientificTabIndex = 0; // 0 = Functions, 1 = Constants
  late final AnimationController _panelSlideController;
  late final Animation<Offset> _panelSlideAnimation;

  // ── Setup mode state ───────────────────────────────────────────────────
  _SetupStep _setupStep = _SetupStep.enterPassword;
  String _firstPassword = '';
  _InlineDialog _dialog = _InlineDialog.none;

  // ── Recovery flow state ───────────────────────────────────────────────
  final TextEditingController _recoveryAnswerController = TextEditingController();
  final TextEditingController _newPinController = TextEditingController();
  final TextEditingController _confirmPinController = TextEditingController();

  final LocalAuthentication _localAuth = LocalAuthentication();

  @override
  void initState() {
    super.initState();

    _cursorController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);

    _panelSlideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _panelSlideAnimation = Tween<Offset>(
      begin: const Offset(1, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _panelSlideController,
      curve: Curves.easeOutCubic,
    ));

    if (widget.setupMode) {
      // Show the setup dialog after the first frame
      WidgetsBinding.instance.addPostFrameCallback((_) {
        setState(() => _dialog = _InlineDialog.setPassword);
      });
    } else if (SettingsService.getBool('fingerprintUnlock') &&
               widget.onUnlock != null) {
      // Trigger biometric auth after first frame
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _attemptBiometricUnlock();
      });
    }
  }

  Future<void> _attemptBiometricUnlock() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();
      if (!canCheck || !isDeviceSupported) return;
      if (!mounted) return;

      final didAuth = await _localAuth.authenticate(
        localizedReason: AppLocalizations.of(context).authenticateToUnlock,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );

      if (didAuth && mounted) {
        IntruderService.resetAttempts();
        _onClear();
        widget.onUnlock?.call();
      }
    } catch (_) {
      // Biometric auth failed or cancelled — user can still use PIN
    }
  }

  @override
  void dispose() {
    _cursorController.dispose();
    _panelSlideController.dispose();
    _recoveryAnswerController.dispose();
    _newPinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  // ── Inline dialog dismiss ──────────────────────────────────────────────

  void _dismissDialog() {
    setState(() => _dialog = _InlineDialog.none);
  }

  // ── Operator error (system snackbar) ───────────────────────────────────

  void _showOperatorError() {
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l.passwordOnlyNumbers),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Calculator logic
  // -------------------------------------------------------------------------

  void _onNumberPressed(String value) {
    // In setup mode, limit to 8 digits
    if (widget.setupMode) {
      final digits = _expression.replaceAll(RegExp(r'[^0-9]'), '');
      if (digits.length >= 8) return;
    }
    setState(() {
      _expression += value;
      _result = '';
    });
  }

  void _onOperatorPressed(String op) {
    if (widget.setupMode) {
      _showOperatorError();
      return;
    }
    setState(() {
      if (_expression.isNotEmpty) {
        _expression += op;
      }
      _result = '';
    });
  }

  void _onDecimalPressed() {
    if (widget.setupMode) {
      _showOperatorError();
      return;
    }
    setState(() {
      final parts = _expression.split(RegExp(r'[+\-×÷^]'));
      final lastPart = parts.isNotEmpty ? parts.last : '';
      if (!lastPart.contains('.')) {
        _expression += '.';
      }
      _result = '';
    });
  }

  void _onClear() {
    setState(() {
      _expression = '';
      _result = '';
    });
  }

  void _onDelete() {
    setState(() {
      if (_expression.isNotEmpty) {
        _expression = _expression.substring(0, _expression.length - 1);
      }
      _result = '';
    });
  }

  void _onParentheses() {
    if (widget.setupMode) {
      _showOperatorError();
      return;
    }
    setState(() {
      final openCount = '('.allMatches(_expression).length;
      final closeCount = ')'.allMatches(_expression).length;
      if (openCount <= closeCount) {
        _expression += '(';
      } else {
        _expression += ')';
      }
      _result = '';
    });
  }

  void _onSqrt() {
    if (widget.setupMode) {
      _showOperatorError();
      return;
    }
    setState(() {
      _expression += '√(';
      _result = '';
    });
  }

  void _onFactorial() {
    if (widget.setupMode) {
      _showOperatorError();
      return;
    }
    setState(() {
      _expression += '!';
      _result = '';
    });
  }

  // ── Secret-PIN check state ────────────────────────────────────────────
  /// True while an Argon2id unlock attempt is running in the background.
  bool _pinCheckInFlight = false;

  /// Last candidate that matched neither the real nor the fake PIN, keyed
  /// with the stored key material so a PIN change invalidates it. Prevents
  /// re-running the (expensive) KDF for the same wrong input.
  String? _lastFailedPinKey;

  /// PINs are 1–8 digits (new PINs must be 4–8; 1–3 digit PINs could be set
  /// by older versions and must still unlock). Anything else is a normal
  /// calculation and never touches the KDF.
  static final _pinShape = RegExp(r'^\d{1,8}$');

  String _pinCacheKey(String candidate) =>
      '$candidate|${SettingsService.getString('encryptedMasterKey')}'
      '|${SettingsService.getRaw('fakeVaultPinHash') ?? ''}'
      '|${SettingsService.getBool('fakeVaultEnabled')}';

  Future<void> _onEquals() async {
    if (widget.setupMode) {
      _onEqualsSetup();
      return;
    }

    final input = _expression.trim();
    if (_pinShape.hasMatch(input)) {
      if (_pinCheckInFlight) return; // ignore repeated "=" while checking
      final handled = await _checkSecretCodes(input);
      if (handled || !mounted) return;
      // Expression edited while we were checking — don't clobber it.
      if (_expression.trim() != input) return;
    }

    // ---- Normal evaluation ----
    setState(() {
      _result = _evaluate(_expression);
    });
  }

  /// Returns true if [input] was a secret code (real PIN, recovery trigger
  /// or fake PIN) and has been handled.
  Future<bool> _checkSecretCodes(String input) async {
    final cacheKey = _pinCacheKey(input);
    final fakeEnabled = SettingsService.getBool('fakeVaultEnabled') &&
        CryptoService.hasFakeVaultPin;

    var realOk = false;
    var fakeOk = false;
    if (cacheKey != _lastFailedPinKey) {
      _pinCheckInFlight = true;
      try {
        // Real and fake checks run in parallel background isolates.
        final results = await Future.wait<bool>([
          CryptoService.unlock(input),
          if (fakeEnabled) CryptoService.verifyFakeVaultPin(input),
        ]);
        realOk = results[0];
        fakeOk = fakeEnabled && results[1];
      } finally {
        _pinCheckInFlight = false;
      }
      if (!realOk && !fakeOk) _lastFailedPinKey = cacheKey;
    }
    if (!mounted) return true;

    if (realOk) {
      _lastFailedPinKey = null;
      IntruderService.resetAttempts();
      _onClear();
      if (widget.onUnlock != null) {
        widget.onUnlock!();
      } else {
        context.go('/permissions');
      }
      return true;
    }

    // Master recovery code (11223344) — only if not matched as password.
    if (input == '11223344') {
      _onClear();
      _showRecoveryQuestionDialog();
      return true;
    }

    if (fakeOk) {
      _onClear();
      widget.onFakeUnlock?.call();
      return true;
    }

    // ---- Wrong password attempt tracking ----
    if (SettingsService.getBool('isSetupComplete')) {
      _handleWrongAttempt();
    }
    return false;
  }

  Future<void> _handleWrongAttempt() async {
    final maxReached = await IntruderService.recordWrongAttempt();
    if (!mounted) return;

    if (maxReached) {
      final max = SettingsService.getInt('wrongPasswordMaxAttempts');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).tooManyWrongAttempts(max)),
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
        ),
      );
      // Reset counter after alert so they can try again
      IntruderService.resetAttempts();
    }
  }

  /// Show recovery question dialog when user enters 11223344.
  /// Uses inline dialog rendering so it appears on top of the calculator overlay.
  static const _questionKeys = [
    "Where's my birthplace?",
    "What is my pet's name?",
    "What is my mother's maiden name?",
    "What was my first school?",
    "What is my favorite movie?",
    "What city was I born in?",
  ];

  String _localizeQuestion(AppLocalizations l, String key) {
    final localized = [
      l.whereIsBirthplace,
      l.whatIsPetName,
      l.whatIsMotherMaidenName,
      l.whatWasFirstSchool,
      l.whatIsFavoriteMovie,
      l.whatCityBornIn,
    ];
    final idx = _questionKeys.indexOf(key);
    if (idx >= 0) return localized[idx];
    return key;
  }

  bool _recoveryBusy = false;

  void _showRecoveryQuestionDialog() {
    if (!CryptoService.hasRecoveryAnswer) {
      setState(() => _dialog = _InlineDialog.recoveryNoQuestion);
      return;
    }

    _recoveryAnswerController.clear();
    setState(() => _dialog = _InlineDialog.recoveryQuestion);
  }

  Future<void> _onRecoveryAnswerSubmit() async {
    if (_recoveryBusy) return;
    final answer = _recoveryAnswerController.text;
    if (answer.trim().isEmpty) {
      setState(() => _dialog = _InlineDialog.recoveryWrongAnswer);
      return;
    }
    setState(() => _recoveryBusy = true);
    // Unwraps the master key via the recovery slot (Argon2id, background
    // isolate). The existing master key is kept — no data is lost.
    final ok = await CryptoService.unlockWithRecoveryAnswer(answer);
    if (!mounted) return;
    setState(() => _recoveryBusy = false);
    if (_dialog != _InlineDialog.recoveryQuestion) return; // cancelled
    if (ok) {
      _recoveryAnswerController.clear();
      _newPinController.clear();
      _confirmPinController.clear();
      setState(() => _dialog = _InlineDialog.setNewPassword);
    } else {
      setState(() => _dialog = _InlineDialog.recoveryWrongAnswer);
    }
  }

  Future<void> _onNewPasswordSubmit() async {
    if (_recoveryBusy) return;
    final newPin = _newPinController.text.trim();
    final confirmPin = _confirmPinController.text.trim();

    if (!RegExp(r'^\d{4,8}$').hasMatch(newPin)) {
      setState(() => _dialog = _InlineDialog.recoveryPasswordLengthError);
      return;
    }

    if (newPin != confirmPin) {
      setState(() => _dialog = _InlineDialog.recoveryPasswordMismatch);
      return;
    }

    if (!CryptoService.isUnlocked) {
      // Recovery answer was not verified in this session.
      setState(() => _dialog = _InlineDialog.recoveryWrongAnswer);
      return;
    }

    setState(() => _recoveryBusy = true);
    try {
      // Re-wrap the existing master key under the new PIN.
      await CryptoService.resetPasswordAfterRecovery(newPin);
    } catch (e) {
      debugPrint('Password reset after recovery failed: $e');
      if (!mounted) return;
      setState(() {
        _recoveryBusy = false;
        _dialog = _InlineDialog.recoveryWrongAnswer;
      });
      return;
    }
    _lastFailedPinKey = null;
    IntruderService.resetAttempts();
    if (!mounted) return;
    setState(() {
      _recoveryBusy = false;
      _dialog = _InlineDialog.recoverySuccess;
    });
  }

  // _showSetNewPasswordDialog is now handled inline via _InlineDialog.setNewPassword

  /// Handle "=" press during setup mode
  void _onEqualsSetup() {
    final digits = _expression.replaceAll(RegExp(r'[^0-9]'), '');

    if (digits.length < 4 || digits.length > 8) {
      setState(() => _dialog = _InlineDialog.lengthError);
      return;
    }

    if (_setupStep == _SetupStep.enterPassword) {
      _firstPassword = digits;
      _onClear();
      setState(() {
        _setupStep = _SetupStep.confirmPassword;
        _dialog = _InlineDialog.confirmPassword;
      });
    } else {
      if (digits == _firstPassword) {
        setState(() => _dialog = _InlineDialog.passwordSetupSuccess);
      } else {
        _onClear();
        setState(() {
          _setupStep = _SetupStep.confirmPassword;
          _dialog = _InlineDialog.mismatch;
        });
      }
    }
  }

  /// Evaluate an expression string supporting +, -, *, /, ^, √, !
  String _evaluate(String expr) {
    try {
      String sanitized = expr
          .replaceAll('×', '*')
          .replaceAll('÷', '/')
          .replaceAll('−', '-');

      sanitized = _resolveSqrt(sanitized);
      sanitized = _resolveFactorial(sanitized);

      final result = _parseExpression(sanitized);
      if (result.isNaN || result.isInfinite) return 'Error';
      if (result == result.roundToDouble() && result.abs() < 1e15) {
        return result.toInt().toString();
      }
      return result
          .toStringAsFixed(8)
          .replaceAll(RegExp(r'0+$'), '')
          .replaceAll(RegExp(r'\.$'), '');
    } catch (_) {
      return 'Error';
    }
  }

  String _resolveSqrt(String expr) {
    final sqrtRegex = RegExp(r'√\(([^)]+)\)');
    return expr.replaceAllMapped(sqrtRegex, (m) {
      final inner = _parseExpression(m.group(1)!);
      return math.sqrt(inner).toString();
    });
  }

  String _resolveFactorial(String expr) {
    final factRegex = RegExp(r'(\d+)!');
    return expr.replaceAllMapped(factRegex, (m) {
      final n = int.parse(m.group(1)!);
      return _factorial(n).toString();
    });
  }

  int _factorial(int n) {
    if (n <= 1) return 1;
    return n * _factorial(n - 1);
  }

  // ---- Recursive descent parser for +, -, *, /, ^ ----

  late String _src;
  late int _pos;

  double _parseExpression(String s) {
    _src = s;
    _pos = 0;
    final val = _exprAddSub();
    return val;
  }

  double _exprAddSub() {
    double left = _exprMulDiv();
    while (_pos < _src.length) {
      final ch = _src[_pos];
      if (ch == '+') {
        _pos++;
        left += _exprMulDiv();
      } else if (ch == '-') {
        _pos++;
        left -= _exprMulDiv();
      } else {
        break;
      }
    }
    return left;
  }

  double _exprMulDiv() {
    double left = _exprPow();
    while (_pos < _src.length) {
      final ch = _src[_pos];
      if (ch == '*') {
        _pos++;
        left *= _exprPow();
      } else if (ch == '/') {
        _pos++;
        left /= _exprPow();
      } else {
        break;
      }
    }
    return left;
  }

  double _exprPow() {
    double base = _exprUnary();
    if (_pos < _src.length && _src[_pos] == '^') {
      _pos++;
      final exp = _exprPow(); // right-associative
      base = math.pow(base, exp).toDouble();
    }
    return base;
  }

  double _exprUnary() {
    if (_pos < _src.length && _src[_pos] == '-') {
      _pos++;
      return -_exprAtom();
    }
    return _exprAtom();
  }

  double _exprAtom() {
    if (_pos < _src.length && _src[_pos] == '(') {
      _pos++;
      final val = _exprAddSub();
      if (_pos < _src.length && _src[_pos] == ')') {
        _pos++;
      }
      return val;
    }
    final start = _pos;
    while (_pos < _src.length && RegExp(r'[\d.]').hasMatch(_src[_pos])) {
      _pos++;
    }
    if (_pos == start) return 0;
    return double.parse(_src.substring(start, _pos));
  }

  // -------------------------------------------------------------------------
  // Build
  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Stack(
      children: [
        // The calculator itself
        Scaffold(
          backgroundColor: AppTheme.surface,
          appBar: AppBar(
            backgroundColor: AppTheme.surface,
            elevation: 0,
            automaticallyImplyLeading: false,
            title: Text(
              AppLocalizations.of(context).calculator,
              style: AppTheme.appFont(
                color: AppTheme.onSurface,
                fontSize: 18,
                fontWeight: FontWeight.w400,
              ),
            ),
            actions: const [],
          ),
          body: Column(
            children: [
              Expanded(flex: 4, child: _buildDisplay()),
              Expanded(flex: 6, child: _buildKeypad()),
            ],
          ),
        ),

        // Inline dialog overlay — rendered inside the calculator's own tree
        // so it appears ON TOP (not behind the Positioned.fill in main.dart).
        if (_dialog != _InlineDialog.none) _buildInlineDialog(),
      ],
    );
  }

  // ── Inline dialog widget ───────────────────────────────────────────────

  Widget _buildInlineDialog() {
    final l = AppLocalizations.of(context);

    // Recovery question dialog — has text field + two buttons
    if (_dialog == _InlineDialog.recoveryQuestion) {
      final questionKey = SettingsService.getString('recoveryQuestion');
      final question = _localizeQuestion(l, questionKey);
      return _inlineBarrier(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _inlineTitle(Icons.lock_reset, AppTheme.primary, l.passwordRecovery),
            const SizedBox(height: 12),
            Text(l.enterAnswerToRecover,
                style: AppTheme.appFont(color: AppTheme.onSurfaceVariant, fontSize: 13, height: 1.5)),
            const SizedBox(height: 14),
            Text(question,
                style: AppTheme.appFont(color: AppTheme.primary, fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            TextField(
              controller: _recoveryAnswerController,
              autofocus: true,
              style: TextStyle(color: AppTheme.onSurface),
              decoration: InputDecoration(
                hintText: l.yourAnswer,
                hintStyle: TextStyle(color: AppTheme.onSurfaceVariant.withAlpha(120)),
                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.outlineVariant)),
                focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.primary)),
              ),
              onSubmitted: (_) => _onRecoveryAnswerSubmit(),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _dismissDialog,
                  child: Text(l.cancel, style: AppTheme.appFont(color: AppTheme.onSurfaceVariant)),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: _recoveryBusy ? null : _onRecoveryAnswerSubmit,
                  child: _recoveryBusy
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(l.confirm, style: AppTheme.appFont(color: AppTheme.primary, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ],
        ),
      );
    }

    // Set new password dialog — has two text fields + two buttons
    if (_dialog == _InlineDialog.setNewPassword) {
      return _inlineBarrier(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _inlineTitle(Icons.lock_outline, AppTheme.primary, l.setPassword),
            const SizedBox(height: 12),
            Text(l.enterNewPasswordDesc,
                style: AppTheme.appFont(color: AppTheme.onSurfaceVariant, fontSize: 13, height: 1.5)),
            const SizedBox(height: 14),
            TextField(
              controller: _newPinController,
              autofocus: true,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 8,
              style: TextStyle(color: AppTheme.onSurface),
              decoration: InputDecoration(
                labelText: l.newPin,
                labelStyle: TextStyle(color: AppTheme.onSurfaceVariant),
                counterStyle: TextStyle(color: AppTheme.onSurfaceVariant),
                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.outlineVariant)),
                focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.primary)),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _confirmPinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 8,
              style: TextStyle(color: AppTheme.onSurface),
              decoration: InputDecoration(
                labelText: l.confirmNewPin,
                labelStyle: TextStyle(color: AppTheme.onSurfaceVariant),
                counterStyle: TextStyle(color: AppTheme.onSurfaceVariant),
                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.outlineVariant)),
                focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.primary)),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _dismissDialog,
                  child: Text(l.cancel, style: AppTheme.appFont(color: AppTheme.onSurfaceVariant)),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: _recoveryBusy ? null : _onNewPasswordSubmit,
                  child: _recoveryBusy
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(l.confirm, style: AppTheme.appFont(color: AppTheme.primary, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ],
        ),
      );
    }

    // Simple message dialogs (icon + title + message + OK button)
    late final IconData icon;
    late final Color iconColor;
    late final String title;
    late final String message;

    switch (_dialog) {
      case _InlineDialog.setPassword:
        icon = Icons.lock_outline;
        iconColor = AppTheme.primary;
        title = l.setPassword;
        message = l.setPasswordDesc;
      case _InlineDialog.confirmPassword:
        icon = Icons.check_circle_outline;
        iconColor = AppTheme.primary;
        title = l.confirmPasswordTitle;
        message = l.confirmPasswordDesc;
      case _InlineDialog.mismatch:
        icon = Icons.error_outline;
        iconColor = AppTheme.error;
        title = l.mismatchTitle;
        message = l.passwordMismatchDesc;
      case _InlineDialog.lengthError:
        icon = Icons.error_outline;
        iconColor = AppTheme.error;
        title = l.invalidPasswordTitle;
        message = l.passwordLengthError;
      case _InlineDialog.recoveryNoQuestion:
        icon = Icons.info_outline;
        iconColor = AppTheme.primary;
        title = l.passwordRecovery;
        message = l.noRecoveryQuestionSet;
      case _InlineDialog.recoveryWrongAnswer:
        icon = Icons.error_outline;
        iconColor = AppTheme.error;
        title = l.incorrectAnswer;
        message = '';
      case _InlineDialog.recoveryPasswordLengthError:
        icon = Icons.error_outline;
        iconColor = AppTheme.error;
        title = l.invalidPasswordTitle;
        message = l.passwordLengthError;
      case _InlineDialog.recoveryPasswordMismatch:
        icon = Icons.error_outline;
        iconColor = AppTheme.error;
        title = l.mismatchTitle;
        message = l.passwordMismatchDesc;
      case _InlineDialog.recoverySuccess:
        icon = Icons.check_circle_outline;
        iconColor = AppTheme.primary;
        title = l.passwordResetSuccess;
        message = '';
      case _InlineDialog.passwordSetupSuccess:
        icon = Icons.check_circle_outline;
        iconColor = AppTheme.primary;
        title = '';
        message = l.passwordSetupSuccessInfo;
      default:
        return const SizedBox.shrink();
    }

    return _inlineBarrier(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _inlineTitle(icon, iconColor, title),
          if (message.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(message,
                style: AppTheme.appFont(color: AppTheme.onSurfaceVariant, fontSize: 14, height: 1.5)),
          ],
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _dialog == _InlineDialog.passwordSetupSuccess
                  ? () {
                      _dismissDialog();
                      widget.onPasswordSet?.call(_firstPassword);
                    }
                  : _dismissDialog,
              child: Text(l.ok,
                  style: AppTheme.appFont(color: AppTheme.primary, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  /// Wraps dialog content with a semi-transparent barrier and centered card.
  Widget _inlineBarrier({required Widget child}) {
    return GestureDetector(
      onTap: () {}, // absorb taps on the barrier
      child: Container(
        color: Colors.black54,
        child: Center(
          child: SingleChildScrollView(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 32),
              child: Material(
                color: AppTheme.surfaceContainerHigh,
                borderRadius: BorderRadius.zero,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Common title row for inline dialogs.
  Widget _inlineTitle(IconData icon, Color iconColor, String title) {
    return Row(
      children: [
        Icon(icon, color: iconColor, size: 24),
        const SizedBox(width: 10),
        Expanded(
          child: Text(title,
              style: AppTheme.appFont(color: AppTheme.onSurface, fontSize: 18, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }

  void _toggleScientificPanel() {
    setState(() {
      _showScientificPanel = !_showScientificPanel;
      if (_showScientificPanel) {
        _panelSlideController.forward();
      } else {
        _panelSlideController.reverse();
      }
    });
  }

  void _onScientificItemPressed(String item) {
    if (widget.setupMode) {
      _showOperatorError();
      return;
    }
    setState(() {
      switch (item) {
        // Functions
        case 'sqrt':
          _expression += '√(';
        case 'cbrt':
          _expression += 'cbrt(';
        case 'root':
          _expression += 'root(';
        case 'rand':
          _expression += math.Random().nextDouble().toStringAsFixed(4);
        case 'randInt':
          _expression += math.Random().nextInt(100).toString();
        case 'abs':
          _expression += 'abs(';
        case 'lg':
          _expression += 'lg(';
        case 'ln':
          _expression += 'ln(';
        case 'log':
          _expression += 'log(';
        case 'min':
          _expression += 'min(';
        case 'max':
          _expression += 'max(';
        case 'fact':
          _expression += '!';
        // Constants
        case 'ans':
          if (_result.isNotEmpty && _result != 'Error') {
            _expression += _result;
          }
        case 'reg':
          // register - no-op placeholder
          break;
        case 'π':
          _expression += math.pi.toStringAsFixed(8);
        case 'e':
          _expression += math.e.toStringAsFixed(8);
        case 'F':
          _expression += '96485.33212'; // Faraday constant
        case 'h':
          _expression += '6.62607015'; // Planck (×10⁻³⁴)
        case 'ħ':
          _expression += '1.054571817'; // reduced Planck
        case 'γ':
          _expression += '0.5772156649'; // Euler-Mascheroni
        case 'φ':
          _expression += '1.6180339887'; // golden ratio
        case 'c':
          _expression += '299792458'; // speed of light
        case 'N':
          _expression += '6.02214076'; // Avogadro (×10²³)
        case 'R':
          _expression += '8.314462618'; // gas constant
        case 'K':
          _expression += '1.380649'; // Boltzmann (×10⁻²³)
        case 'k':
          _expression += '8.9875518'; // Coulomb (×10⁹)
        case 'G':
          _expression += '6.67430'; // gravitational (×10⁻¹¹)
        default:
          _expression += item;
      }
      _result = '';
    });
  }

  Widget _buildScientificPanel() {
    final calcStyle = CalcStyle.current();
    final panelColor = calcStyle.operatorBg;

    final functions = [
      ['sqrt', 'cbrt', 'root'],
      ['rand', 'randInt', 'abs'],
      ['lg', 'ln', 'log'],
      ['min', 'max', 'fact'],
    ];

    final constants = [
      ['ans', 'reg', 'π'],
      ['e', 'F', 'h'],
      ['ħ', 'γ', 'φ'],
      ['c', 'N', 'R'],
      ['K', 'k', 'G'],
    ];

    final items = _scientificTabIndex == 0 ? functions : constants;

    return SlideTransition(
      position: _panelSlideAnimation,
      child: Row(
        children: [
          // Collapse strip on the left edge of the panel
          GestureDetector(
            onTap: _toggleScientificPanel,
            child: Container(
              width: 28,
              color: calcStyle.equalsBg,
              child: Center(
                child: Icon(
                  Icons.chevron_right,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
          ),
          Expanded(
            child: Container(
              color: panelColor,
              child: Column(
          children: [
            // Tab bar
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _scientificTabIndex = 0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: _scientificTabIndex == 0
                                ? Colors.white
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                      child: Text(
                        'FUNCTIONS',
                        textAlign: TextAlign.center,
                        style: AppTheme.appFont(
                          color: _scientificTabIndex == 0
                              ? Colors.white
                              : Colors.white60,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _scientificTabIndex = 1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: _scientificTabIndex == 1
                                ? Colors.white
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                      child: Text(
                        'CONSTANTS',
                        textAlign: TextAlign.center,
                        style: AppTheme.appFont(
                          color: _scientificTabIndex == 1
                              ? Colors.white
                              : Colors.white60,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            // Grid of items
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: items.map((row) {
                  return SizedBox(
                    height: 64,
                    child: Row(
                      children: row.map((item) {
                        return Expanded(
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => _onScientificItemPressed(item),
                              splashColor: Colors.white24,
                              child: Center(
                                child: Text(
                                  item,
                                  style: AppTheme.appFont(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
          ),
        ],
      ),
    );
  }

  Widget _buildDisplay() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      color: AppTheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  _expression,
                  style: AppTheme.appFont(
                    color: AppTheme.onSurface,
                    fontSize: 36,
                    fontWeight: FontWeight.w300,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                ),
              ),
              FadeTransition(
                opacity: _cursorController,
                child: Text(
                  '|',
                  style: AppTheme.appFont(
                    color: AppTheme.primary,
                    fontSize: 36,
                    fontWeight: FontWeight.w300,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  _result,
                  style: AppTheme.appFont(
                    color: AppTheme.onSurface.withAlpha(153),
                    fontSize: 28,
                    fontWeight: FontWeight.w300,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                ),
              ),
              // Scientific panel toggle moved to bottom-center arrow
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKeypad() {
    final calcStyle = CalcStyle.current();
    return Stack(
      children: [
        // Base keypad
        Row(
          children: [
            Expanded(
              flex: 3,
              child: Container(
                color: AppTheme.surfaceContainerHighest,
                child: Column(
                  children: [
                    _buildNumberRow(['7', '8', '9'], calcStyle),
                    _buildNumberRow(['4', '5', '6'], calcStyle),
                    _buildNumberRow(['1', '2', '3'], calcStyle),
                    _buildNumberRow(['0', '.', '='], calcStyle),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 1,
              child: Container(
                color: calcStyle.operatorBg,
                child: Column(
                  children: [
                    _buildOpBtn('CLR'),
                    _buildOpBtn('DEL'),
                    _buildOpBtn('÷', longPress: '√'),
                    _buildOpBtn('×', longPress: '^'),
                    _buildOpBtn('−', longPress: '!'),
                    _buildOpBtn('+', longPress: '()'),
                  ],
                ),
              ),
            ),
            // Arrow strip — own column, distinct color, toggles expand/collapse
            if (!widget.setupMode)
              GestureDetector(
                onTap: _toggleScientificPanel,
                child: Container(
                  width: 28,
                  color: calcStyle.equalsBg,
                  child: Center(
                    child: Icon(
                      _showScientificPanel
                          ? Icons.chevron_right
                          : Icons.chevron_left,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ),
              ),
          ],
        ),
        // Scientific panel overlay (slides in from right, covers right ~75%)
        if (_showScientificPanel || _panelSlideController.isAnimating)
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            left: MediaQuery.of(context).size.width * 0.15,
            child: _buildScientificPanel(),
          ),
      ],
    );
  }

  Widget _buildNumberRow(List<String> labels, CalcStyle calcStyle) {
    return Expanded(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: labels.map((label) {
          return Expanded(child: _buildNumberButton(label, calcStyle));
        }).toList(),
      ),
    );
  }

  Widget _buildNumberButton(String label, CalcStyle calcStyle) {
    final isEquals = label == '=';
    final needsLongPress = isEquals &&
        !widget.setupMode &&
        SettingsService.getString('equalsMode') == 'Long Press';

    return Material(
      color: isEquals ? calcStyle.equalsBg : Colors.transparent,
      child: InkWell(
        onTap: needsLongPress ? null : () => _handleNumberKey(label),
        onLongPress: needsLongPress ? () => _handleNumberKey(label) : null,
        splashColor: calcStyle.equalsBg.withAlpha(40),
        child: Center(
          child: Text(
            label,
            style: AppTheme.appFont(
              color: isEquals ? calcStyle.equalsText : AppTheme.onSurface,
              fontSize: 28,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }

  void _handleNumberKey(String label) {
    switch (label) {
      case '=':
        _onEquals();
      case '.':
        _onDecimalPressed();
      default:
        _onNumberPressed(label);
    }
  }

  Widget _buildOpBtn(String label, {String? longPress}) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _handleOperatorKey(label),
          onLongPress: longPress != null
              ? () => _handleOperatorKey(longPress)
              : null,
          splashColor: Colors.white24,
          child: longPress != null
              ? Stack(
                  children: [
                    Center(
                      child: Text(
                        label,
                        style: AppTheme.appFont(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 6,
                      right: 10,
                      child: Text(
                        longPress,
                        style: AppTheme.appFont(
                          color: Colors.white.withAlpha(120),
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                )
              : Center(
                  child: Text(
                    label,
                    style: AppTheme.appFont(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  void _handleOperatorKey(String label) {
    switch (label) {
      case 'CLR':
        _onClear();
      case 'DEL':
        _onDelete();
      case '√':
        _onSqrt();
      case '!':
        _onFactorial();
      case '()':
        _onParentheses();
      case '÷':
        _onOperatorPressed('÷');
      case '×':
        _onOperatorPressed('×');
      case '−':
        _onOperatorPressed('−');
      case '+':
        _onOperatorPressed('+');
      case '^':
        _onOperatorPressed('^');
    }
  }
}
