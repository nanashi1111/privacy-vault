import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vault_core/vault_core.dart';

import '../../services/app_config.dart';
import '../../services/platform_services.dart';
import '../app.dart';
import '../widgets.dart';

class UnlockScreen extends StatefulWidget {
  const UnlockScreen({super.key, this.onBackToCalculator});

  /// Set when reached from the calculator disguise (CLR long-press).
  final VoidCallback? onBackToCalculator;

  @override
  State<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends State<UnlockScreen> {
  final _pw = TextEditingController();
  String? _error;
  bool _busy = false;
  bool _biometric = false;
  Timer? _countdown;

  @override
  void initState() {
    super.initState();
    _countdown = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && AppScope.of(context).config.throttleRemaining > Duration.zero) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkBiometric());
  }

  @override
  void dispose() {
    _countdown?.cancel();
    _pw.dispose();
    super.dispose();
  }

  Future<void> _checkBiometric() async {
    final primary = AppScope.of(context).config.primary;
    if (primary == null) return;
    final ok = await BiometricUnlock.instance.available() &&
        await BiometricUnlock.instance.isEnrolledFor(primary.path);
    if (!mounted) return;
    setState(() => _biometric = ok);
    // "Fingerprint" login method: prompt immediately, password as fallback.
    if (ok && AppScope.of(context).config.unlockMethod == UnlockMethod.biometric) {
      _unlockBiometric();
    }
  }

  Future<void> _unlock() async {
    final scope = AppScope.of(context);
    if (_pw.text.isEmpty || _busy) return;
    if (scope.config.throttleRemaining > Duration.zero) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await scope.session.unlockWithPassword(_pw.text);
      _pw.clear();
    } on WrongCredentialsException {
      _pw.clear();
      setState(() => _error = 'Wrong password');
    } on VaultInUseException {
      setState(() => _error = 'This vault is already open in another window or app.');
    } on VaultException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _unlockBiometric() async {
    setState(() => _busy = true);
    try {
      final ok = await AppScope.of(context).session.unlockWithBiometrics();
      if (!ok && mounted) setState(() => _error = 'Biometric unlock cancelled');
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _recover() async {
    final scope = AppScope.of(context);
    final code = TextEditingController();
    final newPw = TextEditingController();
    final newPw2 = TextEditingController();
    String? err;
    var busy = false;
    await showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setState) {
          Future<void> submit() async {
            if (!RecoveryCode.looksValid(code.text)) {
              setState(() => err = 'That does not look like a recovery code (32 characters).');
              return;
            }
            if (newPw.text.length < 8 || newPw.text != newPw2.text) {
              setState(() => err = 'New password must be 8+ characters and match.');
              return;
            }
            setState(() {
              busy = true;
              err = null;
            });
            try {
              await scope.session.unlockWithRecovery(code.text);
              await scope.session.vault.changePassword(newPw.text);
              if (c.mounted) Navigator.pop(c);
              if (!mounted) return;
              final again = await confirm(context,
                  title: 'Password changed',
                  message: 'Your vault is open with the new password. Your old recovery code still '
                      'works — generate a new one now?',
                  ok: 'New recovery code');
              if (again && mounted) {
                final fresh = await scope.session.vault.resetRecoveryCode();
                if (mounted) await showRecoveryCodeDialogLite(context, fresh);
              }
            } on WrongCredentialsException {
              setState(() {
                busy = false;
                err = 'Recovery code is not valid for this vault.';
              });
            } catch (e) {
              setState(() {
                busy = false;
                err = '$e';
              });
            }
          }

          return AlertDialog(
            title: const Text('Recover with code'),
            content: SizedBox(
              width: 440,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                  controller: code,
                  autofocus: true,
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(labelText: 'Recovery code', hintText: 'XXXX-XXXX-…'),
                ),
                const SizedBox(height: 12),
                PasswordField(controller: newPw, label: 'New password'),
                const SizedBox(height: 12),
                PasswordField(controller: newPw2, label: 'Confirm new password', onSubmitted: (_) => submit()),
                if (err != null) ...[
                  const SizedBox(height: 12),
                  Text(err!, style: TextStyle(color: Theme.of(c).colorScheme.error)),
                ],
              ]),
            ),
            actions: [
              TextButton(onPressed: busy ? null : () => Navigator.pop(c), child: const Text('Cancel')),
              FilledButton(
                onPressed: busy ? null : submit,
                child: Text(busy ? 'Working…' : 'Unlock & set password'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final t = Theme.of(context).textTheme;
    final primary = scope.config.primary!;
    final wait = scope.config.throttleRemaining;
    final throttled = wait > Duration.zero;
    final others = scope.config.vaults.where((v) => !v.decoy && v.path != primary.path).toList();
    return AuthCard(
      width: 420,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.onBackToCalculator != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: widget.onBackToCalculator,
                icon: const Icon(Icons.calculate_outlined),
                label: const Text('Back to calculator'),
              ),
            ),
          const Center(child: VaultLogo(size: 64)),
          const SizedBox(height: 16),
          Center(child: Text(primary.label, style: t.titleLarge)),
          Center(child: Text('Vault locked', style: t.bodySmall)),
          const SizedBox(height: 22),
          PasswordField(
            controller: _pw,
            label: 'Password',
            autofocus: true,
            enabled: !_busy && !throttled,
            onSubmitted: (_) => _unlock(),
            errorText: throttled
                ? 'Too many attempts — try again in ${wait.inSeconds + 1}s'
                : _error,
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _busy || throttled ? null : _unlock,
            icon: _busy
                ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.lock_open),
            label: Text(_busy ? 'Unlocking…' : 'Unlock'),
          ),
          if (_biometric) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _busy ? null : _unlockBiometric,
              icon: const Icon(Icons.fingerprint),
              label: Text('Unlock with ${BiometricUnlock.instance.label}'),
            ),
          ],
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            TextButton(onPressed: _busy ? null : _recover, child: const Text('Forgot password?')),
            PopupMenuButton<String>(
              tooltip: 'Vaults',
              onSelected: (v) {
                if (v == '__new__') {
                  scope.config.update((c) => c.onboarding = true);
                } else {
                  scope.config.update((c) => c.primaryVaultPath = v);
                }
              },
              itemBuilder: (_) => [
                for (final v in others) PopupMenuItem(value: v.path, child: Text('Switch to “${v.label}”')),
                const PopupMenuItem(value: '__new__', child: Text('Add / create another vault…')),
              ],
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('Vaults'),
                  Icon(Icons.arrow_drop_down),
                ]),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

Future<void> showRecoveryCodeDialogLite(BuildContext context, String code) => showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('New recovery code'),
        content: SizedBox(
          width: 440,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Store this code offline. The previous code no longer works.'),
            const SizedBox(height: 12),
            SelectableText(code, style: const TextStyle(fontFamily: 'monospace', fontSize: 16)),
          ]),
        ),
        actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Done'))],
      ),
    );
