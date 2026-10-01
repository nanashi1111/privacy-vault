import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:vault_core/vault_core.dart';

String formatBytes(int b) {
  if (b < 1024) return '$b B';
  const units = ['KB', 'MB', 'GB', 'TB'];
  double v = b / 1024;
  var i = 0;
  while (v >= 1024 && i < units.length - 1) {
    v /= 1024;
    i++;
  }
  return '${v.toStringAsFixed(v < 10 ? 1 : 0)} ${units[i]}';
}

final _dateFmt = DateFormat('d MMM yyyy, HH:mm');
String formatDate(DateTime d) => _dateFmt.format(d.toLocal());

IconData iconForKind(ItemKind k) => switch (k) {
      ItemKind.image => Icons.image_outlined,
      ItemKind.video => Icons.movie_outlined,
      ItemKind.audio => Icons.music_note_outlined,
      ItemKind.pdf => Icons.picture_as_pdf_outlined,
      ItemKind.text => Icons.description_outlined,
      ItemKind.archive => Icons.folder_zip_outlined,
      ItemKind.document => Icons.article_outlined,
      ItemKind.other => Icons.insert_drive_file_outlined,
    };

Color colorForKind(ItemKind k, ColorScheme s) => switch (k) {
      ItemKind.image => Colors.teal,
      ItemKind.video => Colors.deepPurple,
      ItemKind.audio => Colors.orange,
      ItemKind.pdf => Colors.red,
      ItemKind.text => Colors.blueGrey,
      ItemKind.archive => Colors.brown,
      ItemKind.document => Colors.blue,
      ItemKind.other => s.outline,
    };

/// zxcvbn-lite: rewards length and character variety, penalizes repeats.
({double score, String label}) passwordStrength(String pw) {
  if (pw.isEmpty) return (score: 0, label: '');
  var pool = 0;
  if (RegExp('[a-z]').hasMatch(pw)) pool += 26;
  if (RegExp('[A-Z]').hasMatch(pw)) pool += 26;
  if (RegExp('[0-9]').hasMatch(pw)) pool += 10;
  if (RegExp(r'[^a-zA-Z0-9]').hasMatch(pw)) pool += 33;
  final unique = pw.split('').toSet().length;
  final effLen = (pw.length + unique) / 2;
  final bits = effLen * (pool == 0 ? 1 : (pool.bitLength));
  final score = (bits / 80).clamp(0.0, 1.0);
  final label = score < 0.35
      ? 'Weak'
      : score < 0.6
          ? 'Fair'
          : score < 0.85
              ? 'Good'
              : 'Strong';
  return (score: score, label: label);
}

class StrengthMeter extends StatelessWidget {
  const StrengthMeter({super.key, required this.password});
  final String password;

  @override
  Widget build(BuildContext context) {
    final s = passwordStrength(password);
    final color = s.score < 0.35
        ? Colors.red
        : s.score < 0.6
            ? Colors.orange
            : s.score < 0.85
                ? Colors.lightGreen
                : Colors.green;
    return Row(children: [
      Expanded(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: s.score,
            minHeight: 6,
            color: color,
            backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
          ),
        ),
      ),
      const SizedBox(width: 10),
      SizedBox(width: 56, child: Text(s.label, style: TextStyle(color: color))),
    ]);
  }
}

class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.autofocus = false,
    this.onSubmitted,
    this.errorText,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String label;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;
  final String? errorText;
  final bool enabled;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) => TextField(
        controller: widget.controller,
        obscureText: _obscure,
        autofocus: widget.autofocus,
        enabled: widget.enabled,
        enableSuggestions: false,
        autocorrect: false,
        onSubmitted: widget.onSubmitted,
        decoration: InputDecoration(
          labelText: widget.label,
          errorText: widget.errorText,
          prefixIcon: const Icon(Icons.key_outlined),
          suffixIcon: IconButton(
            tooltip: _obscure ? 'Show' : 'Hide',
            icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
            onPressed: () => setState(() => _obscure = !_obscure),
          ),
        ),
      );
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  String ok = 'OK',
  bool destructive = false,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Text(message),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(backgroundColor: Theme.of(c).colorScheme.error)
              : null,
          onPressed: () => Navigator.pop(c, true),
          child: Text(ok),
        ),
      ],
    ),
  );
  return r ?? false;
}

Future<String?> promptText(
  BuildContext context, {
  required String title,
  String initial = '',
  String label = 'Name',
  String ok = 'Save',
}) {
  final ctl = TextEditingController(text: initial)
    ..selection = TextSelection(baseOffset: 0, extentOffset: initial.lastIndexOf('.') > 0 ? initial.lastIndexOf('.') : initial.length);
  return showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 380,
        child: TextField(
          controller: ctl,
          autofocus: true,
          decoration: InputDecoration(labelText: label),
          onSubmitted: (v) => Navigator.pop(c, v.trim()),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(c, ctl.text.trim()), child: Text(ok)),
      ],
    ),
  );
}

/// How long every toast stays on screen. Flutter makes SnackBars that have
/// an action button persist forever by default (`persist: action != null`),
/// so all toasts go through [appSnackBar] to get a fixed lifetime.
const toastDuration = Duration(seconds: 10);

SnackBar appSnackBar(BuildContext context, String msg, {bool error = false, SnackBarAction? action}) {
  final cs = Theme.of(context).colorScheme;
  return SnackBar(
    content: Text(msg, style: error ? TextStyle(color: cs.onError) : null),
    behavior: SnackBarBehavior.floating,
    width: 460,
    duration: toastDuration,
    persist: false,
    showCloseIcon: true,
    closeIconColor: error ? cs.onError : null,
    action: action,
    backgroundColor: error ? cs.error : null,
  );
}

void toast(BuildContext context, String msg, {bool error = false, SnackBarAction? action}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(appSnackBar(context, msg, error: error, action: action));
}

/// Centered card used by onboarding / unlock screens (CalcSafe styling:
/// flat dark surface, rounded container card).
class AuthCard extends StatelessWidget {
  const AuthCard({super.key, required this.child, this.width = 440});
  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: s.surface,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width),
            child: Container(
              decoration: BoxDecoration(
                color: s.surfaceContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              padding: const EdgeInsets.all(28),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Brand mark in CalcSafe style.
class VaultLogo extends StatelessWidget {
  const VaultLogo({super.key, this.size = 56});
  final double size;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: s.primaryContainer,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(Icons.lock, size: size * 0.52, color: Colors.white),
    );
  }
}

/// "Privacy Vault" wordmark — bold italic primary, like mobile's "CalcSafe".
class BrandTitle extends StatelessWidget {
  const BrandTitle({super.key, this.size = 22, this.subtitle = true});
  final double size;
  final bool subtitle;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text('Privacy Vault',
          style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, fontStyle: FontStyle.italic, color: s.primary)),
      if (subtitle)
        Text('Your secrets, guarded', style: TextStyle(fontSize: 12, color: s.onSurfaceVariant)),
    ]);
  }
}
