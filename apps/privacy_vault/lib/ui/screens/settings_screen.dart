import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:url_launcher/url_launcher.dart';
import 'package:vault_core/vault_core.dart';

import '../../services/app_config.dart';
import '../../services/desktop_shell.dart';
import '../../services/platform_services.dart';
import '../app.dart';
import '../theme.dart';
import '../widgets.dart';
import 'unlock_screen.dart' show showRecoveryCodeDialogLite;

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool? _bioAvailable;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_bioAvailable == null) _loadBio();
  }

  Future<void> _loadBio() async {
    final scope = AppScope.of(context);
    final avail = await BiometricUnlock.instance.available();
    if (mounted && scope.session.isUnlocked) setState(() => _bioAvailable = avail);
  }

  // ───────────────────────────── security actions

  Future<void> _changePassword() async {
    final scope = AppScope.of(context);
    final cur = TextEditingController(), pw = TextEditingController(), pw2 = TextEditingController();
    String? err;
    var busy = false;
    await showDialog(
      context: context,
      builder: (c) => StatefulBuilder(builder: (c, setState) {
        Future<void> submit() async {
          if (pw.text.length < 8 || pw.text != pw2.text) {
            setState(() => err = 'New password must be 8+ characters and match.');
            return;
          }
          setState(() {
            busy = true;
            err = null;
          });
          final v = scope.session.vault;
          final ok = await v.verifyPassword(cur.text);
          if (!ok) {
            setState(() {
              busy = false;
              err = 'Current password is wrong.';
            });
            return;
          }
          await v.changePassword(pw.text);
          if (c.mounted) Navigator.pop(c);
          if (mounted) toast(context, 'Password changed');
        }

        return AlertDialog(
          title: const Text('Change password'),
          content: SizedBox(
            width: 420,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              PasswordField(controller: cur, label: 'Current password', autofocus: true),
              const SizedBox(height: 12),
              PasswordField(controller: pw, label: 'New password'),
              const SizedBox(height: 8),
              ListenableBuilder(listenable: pw, builder: (_, _) => StrengthMeter(password: pw.text)),
              const SizedBox(height: 12),
              PasswordField(controller: pw2, label: 'Confirm new password', onSubmitted: (_) => submit()),
              if (err != null) ...[
                const SizedBox(height: 12),
                Text(err!, style: TextStyle(color: Theme.of(c).colorScheme.error)),
              ],
            ]),
          ),
          actions: [
            TextButton(onPressed: busy ? null : () => Navigator.pop(c), child: const Text('Cancel')),
            FilledButton(onPressed: busy ? null : submit, child: Text(busy ? 'Working…' : 'Change')),
          ],
        );
      }),
    );
  }

  Future<void> _newRecoveryCode() async {
    final ok = await confirm(context,
        title: 'Generate a new recovery code?',
        message: 'Your current recovery code will stop working.',
        ok: 'Generate');
    if (!ok || !mounted) return;
    final code = await AppScope.of(context).session.vault.resetRecoveryCode();
    if (mounted) await showRecoveryCodeDialogLite(context, code);
  }

  // ───────────────────────────── vault actions

  Future<void> _backup() async {
    final scope = AppScope.of(context);
    final stamp = DateTime.now().toIso8601String().substring(0, 10);
    final loc = await getSaveLocation(
      suggestedName: 'privacy-vault-$stamp.${VaultBackup.extension}',
      acceptedTypeGroups: [const XTypeGroup(label: 'Backup', extensions: [VaultBackup.extension])],
    );
    if (loc == null) return;
    var path = loc.path;
    if (!path.endsWith('.${VaultBackup.extension}')) path = '$path.${VaultBackup.extension}';
    scope.session.saveNow();
    try {
      await scope.session.runTask('Backing up vault', (t) async {
        final n = await VaultBackup.create(scope.session.vault.path, path,
            onProgress: (d, total) => t.update(progress: total == 0 ? null : d / total));
        t.update(detail: '$n files → ${p.basename(path)}');
      });
      if (mounted) toast(context, 'Backup saved to $path');
    } catch (e) {
      if (mounted) toast(context, 'Backup failed: $e', error: true);
    }
  }

  Future<void> _verify() async {
    final session = AppScope.of(context).session;
    IntegrityReport? report;
    try {
      await session.runTask('Verifying vault integrity', (t) async {
        report = await session.vault.verify(
            onProgress: (d, total) => t.update(detail: '$d / $total', progress: total == 0 ? null : d / total));
      });
    } catch (e) {
      if (mounted) toast(context, 'Verification failed: $e', error: true);
      return;
    }
    final r = report!;
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (c) => AlertDialog(
        icon: Icon(r.ok ? Icons.verified_outlined : Icons.report_problem_outlined,
            color: r.ok ? Colors.green : Theme.of(c).colorScheme.error),
        title: Text(r.ok ? 'All ${r.checked} files are intact' : 'Problems found'),
        content: SizedBox(
          width: 440,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Checked ${r.checked} encrypted files (every chunk authenticated).'),
            if (r.missing.isNotEmpty) Text('\nMissing (${r.missing.length}): ${r.missing.map((i) => i.name).join(', ')}'),
            if (r.corrupt.isNotEmpty) Text('\nCorrupted (${r.corrupt.length}): ${r.corrupt.map((i) => i.name).join(', ')}'),
            if (r.orphanBlobs.isNotEmpty) Text('\n${r.orphanBlobs.length} unreferenced blob file(s) on disk.'),
            if (!r.ok) const Text('\nRestore the affected files from a backup if you have one.'),
          ]),
        ),
        actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
      ),
    );
  }

  Future<void> _importCalcSafe() async {
    final session = AppScope.of(context).session;
    final ok = await confirm(context,
        title: 'Import from CalcSafe (mobile)',
        message: 'Copy the CalcSafe vault folder from your phone to this computer first. On Android '
            'it is “.calcsafe_not_delete/.vault_data” in internal storage (it contains settings.json, '
            'vault_db.json and .enc files). Then choose that folder and enter your CalcSafe PIN.\n\n'
            'Everything is re-encrypted into this vault; the copied folder is not modified.',
        ok: 'Choose folder…');
    if (!ok) return;
    final dir = await getDirectoryPath(confirmButtonText: 'Import this folder');
    if (dir == null || !mounted) return;
    CalcSafeV1Source src;
    try {
      src = CalcSafeV1Source.open(dir);
    } on VaultException catch (e) {
      if (mounted) toast(context, e.message, error: true);
      return;
    }
    final pinCtl = TextEditingController();
    final pin = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('CalcSafe PIN'),
        content: SizedBox(
          width: 340,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${src.files.length} files and ${src.notes.length} notes found.'),
            const SizedBox(height: 12),
            PasswordField(controller: pinCtl, label: 'PIN', autofocus: true,
                onSubmitted: (v) => Navigator.pop(c, v)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, pinCtl.text), child: const Text('Import')),
        ],
      ),
    );
    if (pin == null || pin.isEmpty || !mounted) return;
    try {
      V1ImportReport? rep;
      await session.runTask('Importing from CalcSafe', (t) async {
        rep = await importCalcSafeV1(session.vault, src, pin,
            onProgress: (d, total) => t.update(detail: '$d / $total files', progress: total == 0 ? null : d / total));
      });
      session.changed();
      final r = rep!;
      if (mounted) {
        toast(context,
            'Imported ${r.imported} files and ${r.notes} notes'
            '${r.missing.isEmpty ? '' : ', ${r.missing.length} missing'}'
            '${r.failed.isEmpty ? '' : ', ${r.failed.length} failed'}.',
            error: r.failed.isNotEmpty);
      }
    } on WrongCredentialsException {
      if (mounted) toast(context, 'Wrong CalcSafe PIN', error: true);
    } catch (e) {
      if (mounted) toast(context, 'Import failed: $e', error: true);
    }
  }

  Future<void> _decoy() async {
    final scope = AppScope.of(context);
    final existing = scope.config.decoy;
    if (existing != null) {
      final ok = await confirm(context,
          title: 'Forget decoy vault?',
          message: 'The decoy password will stop opening it. Its folder stays on disk at\n${existing.path}',
          ok: 'Forget');
      if (ok) scope.config.removeVault(existing.path);
      setState(() {});
      return;
    }
    final pw = TextEditingController(), pw2 = TextEditingController();
    final go = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Create a decoy vault'),
        content: SizedBox(
          width: 440,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text(
              'A second, separate vault opened by a different password from the same unlock screen. '
              'If you are forced to unlock, give the decoy password. Put some harmless files in it so '
              'it looks used.\n\nNote: someone with access to this computer\'s files can see that two '
              'vault folders exist.',
            ),
            const SizedBox(height: 12),
            PasswordField(controller: pw, label: 'Decoy password', autofocus: true),
            const SizedBox(height: 12),
            PasswordField(controller: pw2, label: 'Confirm decoy password'),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Create')),
        ],
      ),
    );
    if (go != true || !mounted) return;
    if (pw.text.length < 8 || pw.text != pw2.text) {
      toast(context, 'Decoy password must be 8+ characters and match.', error: true);
      return;
    }
    if (await scope.session.vault.verifyPassword(pw.text)) {
      if (mounted) toast(context, 'The decoy password must differ from your real password.', error: true);
      return;
    }
    final path = p.join(scope.config.supportDir.path, 'Vaults', 'Archive');
    try {
      final c = await Vault.create(path, pw.text);
      c.vault.lock();
      scope.config.addVault(KnownVault(path: path, label: 'Archive', decoy: true));
      if (mounted) toast(context, 'Decoy vault created. Unlock with its password to add files.');
    } catch (e) {
      if (mounted) toast(context, 'Could not create decoy vault: $e', error: true);
    }
    setState(() {});
  }

  // ───────────────────────────── build

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final cfg = scope.config;
    final session = scope.session;
    if (!session.isUnlocked) return const Scaffold();
    final v = session.vault;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListenableBuilder(
        listenable: cfg,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _section('Login method'),
                  _loginMethodCard(cfg, session.isDecoy),
                  _section('Security'),
                  _card([
                    ListTile(
                      leading: const Icon(Icons.password),
                      title: const Text('Change password'),
                      onTap: _changePassword,
                    ),
                    ListTile(
                      leading: const Icon(Icons.vpn_key_outlined),
                      title: const Text('Generate new recovery code'),
                      subtitle: const Text('Use if you lost the old one or it may be exposed'),
                      onTap: _newRecoveryCode,
                    ),
                    ListTile(
                      leading: const Icon(Icons.timer_outlined),
                      title: const Text('Auto-lock when idle'),
                      trailing: DropdownButton<int>(
                        value: cfg.autoLockMinutes,
                        underline: const SizedBox(),
                        items: const [
                          DropdownMenuItem(value: 1, child: Text('1 minute')),
                          DropdownMenuItem(value: 5, child: Text('5 minutes')),
                          DropdownMenuItem(value: 15, child: Text('15 minutes')),
                          DropdownMenuItem(value: 30, child: Text('30 minutes')),
                          DropdownMenuItem(value: 60, child: Text('1 hour')),
                          DropdownMenuItem(value: 0, child: Text('Never')),
                        ],
                        onChanged: (x) => cfg.update((c) => c.autoLockMinutes = x ?? 5),
                      ),
                    ),
                    SwitchListTile(
                      secondary: const Icon(Icons.desktop_access_disabled_outlined),
                      title: const Text('Lock when the computer sleeps or the screen locks'),
                      value: cfg.lockOnSystemLock,
                      onChanged: (x) => cfg.update((c) => c.lockOnSystemLock = x),
                    ),
                    SwitchListTile(
                      secondary: const Icon(Icons.minimize),
                      title: const Text('Lock when the window is minimized'),
                      value: cfg.lockOnMinimize,
                      onChanged: (x) => cfg.update((c) => c.lockOnMinimize = x),
                    ),
                    ListTile(
                      leading: const Icon(Icons.close),
                      title: const Text('When the window is closed'),
                      trailing: DropdownButton<CloseAction>(
                        value: cfg.closeAction,
                        underline: const SizedBox(),
                        items: const [
                          DropdownMenuItem(value: CloseAction.lockAndHide, child: Text('Lock & keep in tray')),
                          DropdownMenuItem(value: CloseAction.lockAndQuit, child: Text('Lock & quit')),
                        ],
                        onChanged: (x) => cfg.update((c) => c.closeAction = x ?? CloseAction.lockAndHide),
                      ),
                    ),
                    SwitchListTile(
                      secondary: const Icon(Icons.keyboard_outlined),
                      title: Text('Panic hotkey ${DesktopShell.hotkeyLabel}'),
                      subtitle: const Text('Locks and hides the window from any app'),
                      value: cfg.panicHotkey,
                      onChanged: (x) => cfg.update((c) => c.panicHotkey = x),
                    ),
                    if (NativeBridge.instance.supportsContentProtection)
                      SwitchListTile(
                        secondary: const Icon(Icons.screenshot_monitor_outlined),
                        title: const Text('Block screenshots & screen recording'),
                        subtitle: const Text('The window appears blank in captures and screen sharing'),
                        value: cfg.contentProtection,
                        onChanged: (x) => cfg.update((c) => c.contentProtection = x),
                      ),
                    ListTile(
                      leading: const Icon(Icons.content_paste_off_outlined),
                      title: const Text('Clear copied text from clipboard after'),
                      trailing: DropdownButton<int>(
                        value: cfg.clipboardClearSeconds,
                        underline: const SizedBox(),
                        items: const [
                          DropdownMenuItem(value: 15, child: Text('15 s')),
                          DropdownMenuItem(value: 30, child: Text('30 s')),
                          DropdownMenuItem(value: 60, child: Text('1 min')),
                          DropdownMenuItem(value: 0, child: Text('Never')),
                        ],
                        onChanged: (x) => cfg.update((c) => c.clipboardClearSeconds = x ?? 30),
                      ),
                    ),
                    if (!session.isDecoy)
                      ListTile(
                        leading: const Icon(Icons.theater_comedy_outlined),
                        title: Text(cfg.decoy == null ? 'Create decoy vault…' : 'Decoy vault: on'),
                        subtitle: const Text('A second vault opened by a different password'),
                        trailing: cfg.decoy == null ? null : const Text('Forget'),
                        onTap: _decoy,
                      ),
                  ]),
                  _section('Files'),
                  _card([
                    ListTile(
                      leading: const Icon(Icons.file_copy_outlined),
                      title: const Text('After importing, the unencrypted originals'),
                      trailing: DropdownButton<OriginalsAction>(
                        value: cfg.afterImport,
                        underline: const SizedBox(),
                        items: const [
                          DropdownMenuItem(value: OriginalsAction.ask, child: Text('Ask every time')),
                          DropdownMenuItem(value: OriginalsAction.keep, child: Text('Keep')),
                          DropdownMenuItem(value: OriginalsAction.delete, child: Text('Delete')),
                        ],
                        onChanged: (x) => cfg.update((c) => c.afterImport = x ?? OriginalsAction.ask),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.auto_delete_outlined),
                      title: const Text('Empty Trash items older than'),
                      trailing: DropdownButton<int>(
                        value: cfg.trashRetentionDays,
                        underline: const SizedBox(),
                        items: const [
                          DropdownMenuItem(value: 7, child: Text('7 days')),
                          DropdownMenuItem(value: 30, child: Text('30 days')),
                          DropdownMenuItem(value: 90, child: Text('90 days')),
                          DropdownMenuItem(value: 36500, child: Text('Never')),
                        ],
                        onChanged: (x) => cfg.update((c) => c.trashRetentionDays = x ?? 30),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.phone_android_outlined),
                      title: const Text('Import from CalcSafe (mobile)…'),
                      subtitle: const Text('Re-encrypt a CalcSafe vault folder copied from your phone'),
                      onTap: _importCalcSafe,
                    ),
                  ]),
                  _section('Backup & integrity'),
                  _card([
                    ListTile(
                      leading: const Icon(Icons.backup_outlined),
                      title: const Text('Back up vault…'),
                      subtitle: const Text('A single encrypted .pvbackup file, checksum-protected'),
                      onTap: _backup,
                    ),
                    ListTile(
                      leading: const Icon(Icons.fact_check_outlined),
                      title: const Text('Verify integrity'),
                      subtitle: const Text('Decrypts and authenticates every stored file'),
                      onTap: _verify,
                    ),
                    ListTile(
                      leading: const Icon(Icons.folder_outlined),
                      title: const Text('Vault location'),
                      subtitle: Text(v.path),
                      trailing: IconButton(
                        tooltip: 'Show in file manager',
                        icon: const Icon(Icons.open_in_new),
                        onPressed: () => launchUrl(Uri.directory(v.path)),
                      ),
                    ),
                  ]),
                  _section('Appearance'),
                  _card([
                    ListTile(
                      leading: const Icon(Icons.color_lens_outlined),
                      title: const Text('Theme color'),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Wrap(spacing: 10, runSpacing: 10, children: [
                          for (final e in themePresets.entries)
                            Tooltip(
                              message: e.key,
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => cfg.update((c) => c.themeColor = e.key),
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: e.value.$1,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: cfg.themeColor == e.key
                                          ? Theme.of(context).colorScheme.onSurface
                                          : Colors.transparent,
                                      width: 2.5,
                                    ),
                                  ),
                                  child: cfg.themeColor == e.key
                                      ? const Icon(Icons.check, size: 18, color: Colors.black87)
                                      : null,
                                ),
                              ),
                            ),
                        ]),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.palette_outlined),
                      title: const Text('Theme'),
                      trailing: SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment(value: ThemeMode.system, label: Text('System')),
                          ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                          ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                        ],
                        selected: {cfg.themeMode},
                        onSelectionChanged: (s) => cfg.update((c) => c.themeMode = s.first),
                      ),
                    ),
                  ]),
                  _section('About'),
                  _card([
                    ListTile(
                      leading: const Icon(Icons.shield_outlined),
                      title: const Text('Privacy Vault 0.1.0'),
                      subtitle: Text(
                        'Vault format v${VaultHeader.currentVersion} · Argon2id (64 MiB, t=3) · '
                        'ChaCha20-Poly1305 · ${v.activeItems.length} files · '
                        '${formatBytes(v.activeItems.fold(0, (s, i) => s + i.size))}\n'
                        'All data stays on this computer. No accounts, no telemetry.',
                      ),
                      isThreeLine: true,
                    ),
                  ]),
                  const SizedBox(height: 24),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────────────────── login method

  Future<String?> _askPin({required String title, String? message}) {
    final a = TextEditingController(), b = TextEditingController();
    String? err;
    return showDialog<String>(
      context: context,
      builder: (c) => StatefulBuilder(builder: (c, setState) {
        void submit() {
          if (!Vault.isValidPin(a.text)) {
            setState(() => err = 'PIN must be 4–8 digits.');
          } else if (a.text != b.text) {
            setState(() => err = 'PINs do not match.');
          } else {
            Navigator.pop(c, a.text);
          }
        }

        InputDecoration deco(String l) => InputDecoration(labelText: l, prefixIcon: const Icon(Icons.dialpad), counterText: '');
        return AlertDialog(
          title: Text(title),
          content: SizedBox(
            width: 380,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (message != null) ...[Text(message), const SizedBox(height: 14)],
              TextField(
                controller: a,
                autofocus: true,
                obscureText: true,
                maxLength: 8,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: deco('PIN (4–8 digits)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: b,
                obscureText: true,
                maxLength: 8,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: deco('Confirm PIN'),
                onSubmitted: (_) => submit(),
              ),
              if (err != null) ...[
                const SizedBox(height: 10),
                Text(err!, style: TextStyle(color: Theme.of(c).colorScheme.error)),
              ],
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
            FilledButton(onPressed: submit, child: const Text('Save PIN')),
          ],
        );
      }),
    );
  }

  Future<void> _setMethod(UnlockMethod m) async {
    final scope = AppScope.of(context);
    final cfg = scope.config;
    final v = scope.session.vault;
    final current = cfg.unlockMethod;
    if (m == current) return;
    try {
      if (m == UnlockMethod.calculator) {
        final pin = await _askPin(
          title: 'Set calculator PIN',
          message: 'When locked, Privacy Vault looks like a working calculator. Type this PIN and '
              'press = to open the vault. Your password and recovery code keep working '
              '(long-press CLR on the calculator).',
        );
        if (pin == null) return;
        await scope.session.runTask('Securing PIN', (_) => v.setPin(pin));
      } else if (m == UnlockMethod.biometric) {
        if (!await BiometricUnlock.instance.available()) {
          if (mounted) toast(context, '${BiometricUnlock.instance.label} is not available on this computer', error: true);
          return;
        }
        if (!await BiometricUnlock.instance.isEnrolled(v)) await BiometricUnlock.instance.enroll(v);
      }
      // Leaving a method removes the key material it needed.
      if (current == UnlockMethod.calculator && m != UnlockMethod.calculator) v.removePin();
      if (current == UnlockMethod.biometric && m != UnlockMethod.biometric) {
        await BiometricUnlock.instance.disable(v);
      }
      cfg.update((c) => c.unlockMethod = m);
      await _loadBio();
      if (mounted) toast(context, 'Login method: ${_methodLabel(m)}');
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    }
  }

  String _methodLabel(UnlockMethod m) => switch (m) {
        UnlockMethod.calculator => 'Calculator',
        UnlockMethod.password => 'Password',
        UnlockMethod.biometric => BiometricUnlock.instance.label,
      };

  Future<void> _changePin() async {
    final scope = AppScope.of(context);
    final pin = await _askPin(title: 'Change calculator PIN');
    if (pin == null) return;
    await scope.session.runTask('Securing PIN', (_) => scope.session.vault.setPin(pin));
    if (mounted) toast(context, 'PIN changed');
  }

  Future<void> _setDecoyPin() async {
    final scope = AppScope.of(context);
    final decoy = scope.config.decoy;
    if (decoy == null) return;
    final pwCtl = TextEditingController();
    final pw = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Decoy vault PIN'),
        content: SizedBox(
          width: 380,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Enter the decoy vault password to give it its own calculator PIN.'),
            const SizedBox(height: 12),
            PasswordField(controller: pwCtl, label: 'Decoy password', autofocus: true,
                onSubmitted: (v) => Navigator.pop(c, v)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, pwCtl.text), child: const Text('Next')),
        ],
      ),
    );
    if (pw == null || pw.isEmpty || !mounted) return;
    final pin = await _askPin(title: 'Decoy PIN', message: 'Must differ from your real PIN.');
    if (pin == null) return;
    try {
      await scope.session.runTask('Securing decoy PIN', (_) async {
        final d = await Vault.unlock(decoy.path, pw);
        try {
          await d.setPin(pin);
        } finally {
          d.lock();
        }
      });
      if (mounted) {
        toast(context, 'Decoy PIN set');
        setState(() {});
      }
    } on WrongCredentialsException {
      if (mounted) toast(context, 'Wrong decoy password', error: true);
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    }
  }

  Widget _loginMethodCard(AppConfig cfg, bool isDecoy) {
    final cs = Theme.of(context).colorScheme;
    final methods = [
      (UnlockMethod.calculator, Icons.calculate_outlined, 'Calculator',
          'Disguised as a calculator — type your PIN and press ='),
      (UnlockMethod.password, Icons.password, 'Password', 'Standard unlock screen'),
      if (BiometricUnlock.instance.platformSupported)
        (UnlockMethod.biometric, Icons.fingerprint, BiometricUnlock.instance.label,
            _bioAvailable == false ? 'Not available on this computer' : 'Fingerprint / face, password as fallback'),
    ];
    final calc = cfg.unlockMethod == UnlockMethod.calculator;
    final style = CalcStyle.byName(cfg.calculatorStyle);
    return _card([
      Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          for (final (m, icon, title, sub) in methods)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Material(
                  color: cfg.unlockMethod == m ? cs.primary.withAlpha(31) : cs.surfaceContainer,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: cfg.unlockMethod == m ? cs.primary : Colors.transparent, width: 1.5),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: isDecoy ? null : () => _setMethod(m),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Icon(icon, color: cfg.unlockMethod == m ? cs.primary : cs.onSurfaceVariant),
                          const Spacer(),
                          if (cfg.unlockMethod == m) Icon(Icons.check_circle, size: 18, color: cs.primary),
                        ]),
                        const SizedBox(height: 10),
                        Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                        const SizedBox(height: 2),
                        Text(sub, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      ),
      if (calc) ...[
        ListTile(
          leading: const Icon(Icons.dialpad),
          title: const Text('Change PIN'),
          enabled: !isDecoy,
          onTap: _changePin,
        ),
        if (cfg.decoy != null && !isDecoy)
          ListTile(
            leading: const Icon(Icons.theater_comedy_outlined),
            title: const Text('Decoy vault PIN'),
            subtitle: Text(Vault.hasPinSlot(cfg.decoy!.path)
                ? 'Set — this PIN opens the decoy vault'
                : 'Not set — the decoy vault cannot be opened from the calculator'),
            onTap: _setDecoyPin,
          ),
        ListTile(
          leading: const Icon(Icons.touch_app_outlined),
          title: const Text('Unlock with'),
          subtitle: const Text('Long press is harder to trigger by accident (Shift+Enter on keyboard)'),
          trailing: SegmentedButton<EqualsMode>(
            segments: const [
              ButtonSegment(value: EqualsMode.shortPress, label: Text('Press =')),
              ButtonSegment(value: EqualsMode.longPress, label: Text('Hold =')),
            ],
            selected: {cfg.equalsMode},
            onSelectionChanged: (v) => cfg.update((c) => c.equalsMode = v.first),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.palette_outlined),
          title: Text('Calculator style · ${style.name}'),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final st in CalcStyle.all)
                Tooltip(
                  message: st.name,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => cfg.update((c) => c.calculatorStyle = st.name),
                    child: Container(
                      width: 52,
                      height: 40,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: st.name == style.name ? cs.onSurface : Colors.transparent, width: 2),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Row(children: [
                        Expanded(flex: 3, child: Container(color: cs.surfaceContainerHighest,
                            alignment: Alignment.center,
                            child: Text('=', style: TextStyle(color: st.equalsBg, fontWeight: FontWeight.w700)))),
                        Expanded(flex: 2, child: Container(color: st.operatorBg)),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: const Text('Forgot the PIN?'),
          subtitle: const Text('Long-press CLR on the calculator for ~2 seconds to use your password or recovery code.'),
          dense: true,
        ),
      ],
    ]);
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 20, 8, 8),
        child: Text(title.toUpperCase(), style: Theme.of(context).textTheme.labelMedium),
      );

  Widget _card(List<Widget> children) => Card(child: Column(children: children));
}
