import 'package:flutter/material.dart';

import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/services/settings_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';
import 'lock_type_screen.dart';
import 'recovery_question_screen.dart';
import 'settings_widgets.dart';

class SafeSettingsScreen extends StatefulWidget {
  const SafeSettingsScreen({super.key});

  @override
  State<SafeSettingsScreen> createState() => _SafeSettingsScreenState();
}

class _SafeSettingsScreenState extends State<SafeSettingsScreen> {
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
          l.safe,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: ListView(
        children: [
          SettingsTileNav(
            label: l.lockType,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const LockTypeScreen()),
              );
              setState(() {});
            },
          ),
          const SettingsDivider(),
          SettingsTileNav(
            label: l.passwordRecoveryQuestion,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const RecoveryQuestionScreen()),
              );
              setState(() {});
            },
          ),
          const SettingsDivider(),
          SettingsTileNav(
            label: l.screenOffAction,
            subtitle: l.screenOffActionDesc,
            trailing: SettingsService.getString('screenOffAction'),
            onTap: _showScreenOffActionDialog,
          ),
          const SettingsDivider(),
          SettingsTileNav(
            label: l.tempFileDeletion,
            subtitle: l.tempFileDeletionDesc,
            onTap: _showTempFileDeletionDialog,
          ),
        ],
      ),
    );
  }

  Future<void> _showScreenOffActionDialog() async {
    final l = AppLocalizations.of(context);
    final options = [l.noAction, l.lockAgain, l.goToHomeScreen];
    final current = SettingsService.getString('screenOffAction');
    final result = await showRadioDialog<String>(
      context: context,
      title: l.screenOffAction,
      items: options.map((o) => RadioItem(value: o, label: o)).toList(),
      current: current,
    );
    if (result != null) {
      await SettingsService.set('screenOffAction', result);
      setState(() {});
    }
  }

  Future<void> _showTempFileDeletionDialog() async {
    final l = AppLocalizations.of(context);
    final items = [
      RadioItem(
          value: 'on_lock',
          label: l.tempFileDeletionDesc),
      RadioItem(
          value: 'on_exit',
          label: l.tempFileDeletionExit),
    ];
    final current = SettingsService.getString('tempFileDeletion');
    final result = await showRadioDialog<String>(
      context: context,
      title: l.tempFileDeletion,
      items: items,
      current: current,
    );
    if (result != null) {
      await SettingsService.set('tempFileDeletion', result);
      setState(() {});
    }
  }
}
