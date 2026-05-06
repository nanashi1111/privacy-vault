import 'package:flutter/material.dart';

import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/services/crypto_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';
import 'settings_widgets.dart';

class LockTypeScreen extends StatefulWidget {
  const LockTypeScreen({super.key});

  @override
  State<LockTypeScreen> createState() => _LockTypeScreenState();
}

class _LockTypeScreenState extends State<LockTypeScreen> {
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        backgroundColor: AppTheme.surface,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          l.lockType,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: ListView(
        children: [
          SettingsTileNav(
            label: l.changeUnlockPin,
            onTap: _showChangePinDialog,
          ),
        ],
      ),
    );
  }

  Future<void> _showChangePinDialog() async {
    final l = AppLocalizations.of(context);
    final oldController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        String? errorText;
        var busy = false;
        return StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            backgroundColor: AppTheme.surfaceContainerHigh,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(
              l.changeUnlockPin,
              style: AppTheme.appFont(
                color: AppTheme.onSurface,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: oldController,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 8,
                    style: TextStyle(color: AppTheme.onSurface),
                    decoration: InputDecoration(
                      labelText: l.currentPin,
                      labelStyle: AppTheme.appFont(color: AppTheme.onSurfaceVariant),
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: newController,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 8,
                    style: TextStyle(color: AppTheme.onSurface),
                    decoration: InputDecoration(
                      labelText: l.newPin,
                      labelStyle: AppTheme.appFont(color: AppTheme.onSurfaceVariant),
                      counterText: '',
                      helperText: '4–8 digits',
                      helperStyle:
                          AppTheme.appFont(color: AppTheme.onSurfaceVariant, fontSize: 11),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: confirmController,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 8,
                    style: TextStyle(color: AppTheme.onSurface),
                    decoration: InputDecoration(
                      labelText: l.confirmNewPin,
                      labelStyle: AppTheme.appFont(color: AppTheme.onSurfaceVariant),
                      counterText: '',
                    ),
                  ),
                  if (errorText != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      errorText!,
                      style: AppTheme.appFont(color: Colors.redAccent, fontSize: 13),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l.cancel,
                    style: AppTheme.appFont(color: AppTheme.onSurfaceVariant)),
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () async {
                        final newPin = newController.text;
                        if (!RegExp(r'^\d{4,8}$').hasMatch(newPin)) {
                          setDialogState(() => errorText = l.pinMinDigits);
                          return;
                        }
                        if (newPin != confirmController.text) {
                          setDialogState(() => errorText = l.pinsDoNotMatch);
                          return;
                        }
                        setDialogState(() {
                          busy = true;
                          errorText = null;
                        });
                        // Verifies the old PIN by unwrapping the master key
                        // (Argon2id, background isolate) and re-wraps it.
                        final ok = await CryptoService.changePassword(
                            oldController.text, newPin);
                        if (!ctx.mounted) return;
                        if (!ok) {
                          setDialogState(() {
                            busy = false;
                            errorText = l.currentPinIncorrect;
                          });
                          return;
                        }
                        Navigator.pop(ctx, true);
                      },
                child: busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(l.save,
                        style: AppTheme.appFont(
                            color: AppTheme.primary,
                            fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        );
      },
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.pinChangedSuccessfully)),
      );
    }
    // Don't manually dispose controllers — they are still referenced by
    // TextField widgets during the dialog's deactivation phase. Disposing
    // them here causes the '_dependents.isEmpty' assertion. The controllers
    // are local variables and will be garbage-collected.
  }
}
