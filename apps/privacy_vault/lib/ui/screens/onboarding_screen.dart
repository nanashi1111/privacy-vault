import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:vault_core/vault_core.dart';

import '../../services/app_config.dart';
import '../../services/platform_services.dart';
import '../app.dart';
import '../widgets.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

enum _Step { welcome, create }

class _OnboardingScreenState extends State<OnboardingScreen> {
  _Step _step = _Step.welcome;

  @override
  Widget build(BuildContext context) {
    return switch (_step) {
      _Step.welcome => _Welcome(onCreate: () => setState(() => _step = _Step.create)),
      _Step.create => CreateVaultPage(onBack: () => setState(() => _step = _Step.welcome)),
    };
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.onCreate});
  final VoidCallback onCreate;

  Future<void> _openExisting(BuildContext context) async {
    final scope = AppScope.of(context);
    final dir = await getDirectoryPath(confirmButtonText: 'Open vault');
    if (dir == null || !context.mounted) return;
    try {
      Vault.readHeader(dir);
    } on VaultException catch (e) {
      toast(context, e.message, error: true);
      return;
    }
    scope.config.addVault(KnownVault(path: dir, label: p.basename(dir)), makePrimary: true);
  }

  Future<void> _restore(BuildContext context) async {
    final scope = AppScope.of(context);
    final file = await openFile(acceptedTypeGroups: [
      const XTypeGroup(label: 'Privacy Vault backup', extensions: [VaultBackup.extension]),
    ]);
    if (file == null || !context.mounted) return;
    final stamp = DateTime.now().toIso8601String().substring(0, 10);
    var dest = p.join(scope.config.supportDir.path, 'Vaults', 'Restored $stamp');
    var n = 2;
    while (Directory(dest).existsSync()) {
      dest = p.join(scope.config.supportDir.path, 'Vaults', 'Restored $stamp ($n)');
      n++;
    }
    final progress = ValueNotifier<double?>(null);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        title: const Text('Restoring backup…'),
        content: SizedBox(
          width: 360,
          child: ValueListenableBuilder(
            valueListenable: progress,
            builder: (_, v, _) => LinearProgressIndicator(value: v),
          ),
        ),
      ),
    );
    try {
      await VaultBackup.restore(file.path, dest,
          onProgress: (d, t) => progress.value = t == 0 ? null : d / t);
      if (!context.mounted) return;
      Navigator.pop(context);
      scope.config.addVault(KnownVault(path: dest, label: 'Restored $stamp'), makePrimary: true);
      toast(context, 'Backup restored. Unlock it with the password it had when backed up.');
    } catch (e) {
      try {
        if (Directory(dest).existsSync()) Directory(dest).deleteSync(recursive: true);
      } catch (_) {}
      if (!context.mounted) return;
      Navigator.pop(context);
      toast(context, 'Restore failed: ${e is VaultException ? e.message : e}', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scope = AppScope.of(context);
    return AuthCard(
      width: 560,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (scope.config.primary != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => scope.config.update((c) => c.onboarding = false),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Back to unlock'),
              ),
            ),
          const VaultLogo(),
          const SizedBox(height: 18),
          Text('Privacy Vault', style: t.headlineMedium),
          const SizedBox(height: 6),
          Text(
            'An encrypted space on this computer for files, photos, videos and notes. '
            'Everything is encrypted with your password — nothing leaves this device.',
            style: t.bodyMedium,
          ),
          const SizedBox(height: 24),
          _Choice(
            icon: Icons.add_moderator_outlined,
            title: 'Create a new vault',
            subtitle: 'Recommended for first-time setup',
            primary: true,
            onTap: onCreate,
          ),
          _Choice(
            icon: Icons.folder_open_outlined,
            title: 'Open an existing vault folder',
            subtitle: 'e.g. on a USB drive or synced folder',
            onTap: () => _openExisting(context),
          ),
          _Choice(
            icon: Icons.settings_backup_restore_outlined,
            title: 'Restore from backup',
            subtitle: '.${VaultBackup.extension} file',
            onTap: () => _restore(context),
          ),
          const SizedBox(height: 8),
          Text(
            'Coming from CalcSafe on your phone? Create a vault first, then use '
            'Settings → Import from CalcSafe.',
            style: t.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.primary = false,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: primary ? s.primaryContainer : s.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Icon(icon, color: primary ? s.onPrimaryContainer : s.primary),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ]),
              ),
              const Icon(Icons.chevron_right),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Password + location form. After creation the recovery code is shown and
/// the user must confirm they stored it before entering the vault.
class CreateVaultPage extends StatefulWidget {
  const CreateVaultPage({super.key, required this.onBack});
  final VoidCallback onBack;

  @override
  State<CreateVaultPage> createState() => _CreateVaultPageState();
}

class _CreateVaultPageState extends State<CreateVaultPage> {
  final _name = TextEditingController(text: 'Personal');
  final _pw = TextEditingController();
  final _pw2 = TextEditingController();
  String? _location;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _pw.addListener(() => setState(() {}));
  }

  Future<void> _chooseLocation() async {
    final dir = await getDirectoryPath(confirmButtonText: 'Use this folder');
    if (dir != null) setState(() => _location = p.join(dir, _name.text.trim().isEmpty ? 'Privacy Vault' : _name.text.trim()));
  }

  Future<void> _create() async {
    final scope = AppScope.of(context);
    setState(() => _error = null);
    if (_pw.text.length < 8) {
      setState(() => _error = 'Use at least 8 characters.');
      return;
    }
    if (_pw.text != _pw2.text) {
      setState(() => _error = 'Passwords do not match.');
      return;
    }
    final label = _name.text.trim().isEmpty ? 'Personal' : _name.text.trim();
    var path = _location ?? p.join(scope.config.supportDir.path, 'Vaults', label);
    var n = 2;
    final base = path;
    while (Directory(path).existsSync() && Directory(path).listSync().isNotEmpty) {
      path = '$base $n';
      n++;
    }
    setState(() => _busy = true);
    try {
      // Attached to the session only after the recovery code is confirmed.
      final c = await Vault.create(path, _pw.text);
      if (!mounted) return;
      final ok = await showRecoveryCodeDialog(context, c.recoveryCode, firstTime: true);
      if (!ok) {
        c.vault.lock();
        Directory(path).deleteSync(recursive: true);
        setState(() => _busy = false);
        return;
      }
      await scope.session.adopt(c.vault, label);
    } on VaultException catch (e) {
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scope = AppScope.of(context);
    return AuthCard(
      width: 500,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            IconButton(onPressed: _busy ? null : widget.onBack, icon: const Icon(Icons.arrow_back)),
            const SizedBox(width: 4),
            Text('Create your vault', style: t.titleLarge),
          ]),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Vault name', prefixIcon: Icon(Icons.label_outline)),
          ),
          const SizedBox(height: 12),
          PasswordField(controller: _pw, label: 'Password', autofocus: true),
          const SizedBox(height: 8),
          StrengthMeter(password: _pw.text),
          const SizedBox(height: 12),
          PasswordField(controller: _pw2, label: 'Confirm password', onSubmitted: (_) => _create(), errorText: _error),
          const SizedBox(height: 12),
          Text(
            'Use a long passphrase (4+ random words works well). There is no '
            '"forgot password" without the recovery code shown next.',
            style: t.bodySmall,
          ),
          const SizedBox(height: 12),
          Row(children: [
            const Icon(Icons.folder_outlined, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _location ?? '${p.join(scope.config.supportDir.path, 'Vaults')}${p.separator}…',
                style: t.bodySmall,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton(onPressed: _busy ? null : _chooseLocation, child: const Text('Change…')),
          ]),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : _create,
            icon: _busy
                ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.lock_outline),
            label: Text(_busy ? 'Creating…' : 'Create vault'),
          ),
        ],
      ),
    );
  }
}

/// Shows a recovery code once. Returns true when the user confirmed storing it.
Future<bool> showRecoveryCodeDialog(BuildContext context, String code, {bool firstTime = false}) async {
  final scope = AppScope.of(context);
  var stored = false;
  final r = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (c) => StatefulBuilder(
      builder: (c, setState) => AlertDialog(
        icon: const Icon(Icons.vpn_key_outlined),
        title: const Text('Your recovery code'),
        content: SizedBox(
          width: 460,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text(
              'If you forget your password, this code is the ONLY way back into the vault. '
              'Store it offline (paper, password manager). It will not be shown again.',
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(c).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: SelectableText(
                code,
                textAlign: TextAlign.center,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 17, letterSpacing: 1.2, height: 1.5),
              ),
            ),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              TextButton.icon(
                icon: const Icon(Icons.copy, size: 16),
                label: Text('Copy (clears in ${scope.config.clipboardClearSeconds}s)'),
                onPressed: () => ClipboardGuard.copy(code, clearAfterSeconds: scope.config.clipboardClearSeconds),
              ),
              TextButton.icon(
                icon: const Icon(Icons.save_alt, size: 16),
                label: const Text('Save as file…'),
                onPressed: () async {
                  final loc = await getSaveLocation(suggestedName: 'privacy-vault-recovery-code.txt');
                  if (loc == null) return;
                  File(loc.path).writeAsStringSync(
                      'Privacy Vault recovery code\n\n$code\n\nKeep this file offline and private.\n');
                },
              ),
            ]),
            CheckboxListTile(
              value: stored,
              onChanged: (v) => setState(() => stored = v ?? false),
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('I have stored my recovery code safely'),
            ),
          ]),
        ),
        actions: [
          if (firstTime) TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel setup')),
          FilledButton(onPressed: stored ? () => Navigator.pop(c, true) : null, child: const Text('Continue')),
        ],
      ),
    ),
  );
  return r ?? false;
}
