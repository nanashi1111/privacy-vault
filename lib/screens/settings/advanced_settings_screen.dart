import 'package:flutter/material.dart';

import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/services/crypto_service.dart';
import 'package:calculator_vault/services/settings_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';
import 'intruder_selfie_screen.dart';
import 'settings_widgets.dart';

class AdvancedSettingsScreen extends StatefulWidget {
  const AdvancedSettingsScreen({super.key});

  @override
  State<AdvancedSettingsScreen> createState() => _AdvancedSettingsScreenState();
}

class _AdvancedSettingsScreenState extends State<AdvancedSettingsScreen> {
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
          l.advanced,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: ListView(
        children: [
          // Intruder Selfie
          SettingsTileToggle(
            label: l.intruderSelfie,
            subtitle: l.intruderSelfieDesc,
            value: SettingsService.getBool('intruderSelfie'),
            onChanged: (v) async {
              await SettingsService.set('intruderSelfie', v);
              setState(() {});
            },
          ),
          if (SettingsService.getBool('intruderSelfie'))
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: SettingsTileNav(
                label: l.viewIntruderSelfies,
                subtitle: l.viewIntruderSelfiesDesc,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const IntruderSelfieScreen(),
                    ),
                  );
                },
              ),
            ),
          const SettingsDivider(),

          // Break-in Alert
          SettingsTileToggle(
            label: l.breakInAlert,
            subtitle: l.breakInAlertDesc,
            value: SettingsService.getBool('breakInAlert'),
            onChanged: (v) async {
              await SettingsService.set('breakInAlert', v);
              setState(() {});
            },
          ),
          const SettingsDivider(),

          // Wrong Password Alert
          SettingsTileNav(
            label: l.wrongPasswordAlert,
            subtitle: l.wrongPasswordAlertDesc,
            trailing:
                '${SettingsService.getInt('wrongPasswordMaxAttempts')} ${l.attempts}',
            onTap: _showMaxAttemptsDialog,
          ),
          const SettingsDivider(),

          // Fake Vault
          SettingsTileToggle(
            label: l.fakeVault,
            subtitle: l.fakeVaultDesc,
            value: SettingsService.getBool('fakeVaultEnabled'),
            onChanged: (v) async {
              await SettingsService.set('fakeVaultEnabled', v);
              setState(() {});
              if (v && mounted) {
                _showSetFakeVaultPinDialog();
              }
            },
          ),
          if (SettingsService.getBool('fakeVaultEnabled')) ...[
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: SettingsTileNav(
                label: l.changeFakeVaultPin,
                // Only a salted hash is stored, so the PIN can't be shown.
                subtitle: CryptoService.hasFakeVaultPin
                    ? l.fakeVaultPinCurrent('••••')
                    : l.setFakeVaultPin,
                onTap: _showSetFakeVaultPinDialog,
              ),
            ),
          ],
          const SettingsDivider(),

          // Screen Down to Close
          SettingsTileToggle(
            label: l.flipToClose,
            subtitle: l.flipToCloseDesc,
            value: SettingsService.getBool('screenDownToClose'),
            onChanged: (v) async {
              await SettingsService.set('screenDownToClose', v);
              setState(() {});
            },
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Future<void> _showMaxAttemptsDialog() async {
    final l = AppLocalizations.of(context);
    final options = [4, 5, 6, 7];
    final current = SettingsService.getInt('wrongPasswordMaxAttempts');
    final result = await showRadioDialog<int>(
      context: context,
      title: l.wrongPasswordAlert,
      items: options
          .map((o) => RadioItem(value: o, label: '$o ${l.attempts}'))
          .toList(),
      current: current,
    );
    if (result != null) {
      await SettingsService.set('wrongPasswordMaxAttempts', result);
      setState(() {});
    }
  }

  Future<void> _showSetFakeVaultPinDialog() async {
    final l = AppLocalizations.of(context);
    final controller = TextEditingController();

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
              l.setFakeVaultPin,
              style: AppTheme.appFont(
                color: AppTheme.onSurface,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.fakeVaultPinDesc,
                  style: AppTheme.appFont(
                    color: AppTheme.onSurfaceVariant,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  style: TextStyle(color: AppTheme.onSurface),
                  decoration: InputDecoration(
                    labelText: l.fakeVaultPin,
                    labelStyle:
                        AppTheme.appFont(color: AppTheme.onSurfaceVariant),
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
            actions: [
              TextButton(
                onPressed: () {
                  FocusScope.of(ctx).unfocus();
                  Navigator.pop(ctx);
                },
                child: Text(l.cancel,
                    style:
                        AppTheme.appFont(color: AppTheme.onSurfaceVariant)),
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () async {
                        FocusScope.of(ctx).unfocus();
                        final pin = controller.text;
                        if (!RegExp(r'^\d{4,8}$').hasMatch(pin)) {
                          setDialogState(() => errorText = l.pinMinDigits);
                          return;
                        }
                        setDialogState(() {
                          busy = true;
                          errorText = null;
                        });
                        // The fake PIN must not open the real vault.
                        final isRealPin =
                            await CryptoService.verifyPassword(pin);
                        if (!ctx.mounted) return;
                        if (isRealPin) {
                          setDialogState(() {
                            busy = false;
                            errorText = l.fakePinMustDiffer;
                          });
                          return;
                        }
                        try {
                          await CryptoService.setFakeVaultPin(pin);
                        } catch (e) {
                          debugPrint('Saving fake vault PIN failed: $e');
                          if (!ctx.mounted) return;
                          setDialogState(() => busy = false);
                          return;
                        }
                        if (!ctx.mounted) return;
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

    if (result != true && !CryptoService.hasFakeVaultPin) {
      // Enabled without ever setting a PIN: keep the fake vault disabled.
      await SettingsService.set('fakeVaultEnabled', false);
    }
    if (mounted) setState(() {});
    controller.dispose();
  }
}
