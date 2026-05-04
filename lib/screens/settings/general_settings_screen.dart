import 'package:flutter/material.dart';

import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/main.dart' show themeColorNotifier;
import 'package:calculator_vault/services/settings_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';
import 'settings_widgets.dart';

class GeneralSettingsScreen extends StatefulWidget {
  const GeneralSettingsScreen({super.key});

  @override
  State<GeneralSettingsScreen> createState() => _GeneralSettingsScreenState();
}

class _GeneralSettingsScreenState extends State<GeneralSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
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
          l.general,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: ListView(
        children: [
          SettingsTileNav(
            label: l.themeManager,
            trailing: SettingsService.getString('themeColor'),
            onTap: _showThemeManagerDialog,
          ),
          const SettingsDivider(),
          SettingsTileToggle(
            label: l.recycleBinSetting,
            subtitle: l.recycleBinDesc,
            value: SettingsService.getBool('recycleBinEnabled'),
            onChanged: (v) async {
              await SettingsService.set('recycleBinEnabled', v);
              setState(() {});
            },
          ),
          const SettingsDivider(),
          SettingsTileToggle(
            label: l.showHighestQuality,
            value: SettingsService.getBool('showHighestQuality'),
            onChanged: (v) async {
              await SettingsService.set('showHighestQuality', v);
              setState(() {});
            },
          ),
          const SettingsDivider(),
          SettingsTileNav(
            label: l.slideshowInterval,
            trailing: '${SettingsService.getInt('slideshowInterval')} ${l.sec}',
            onTap: () => _showSlideshowIntervalDialog(),
          ),
          const SettingsDivider(),
          SettingsTileNav(
            label: l.slideshowTransition,
            trailing: SettingsService.getString('slideshowTransition'),
            onTap: () => _showSlideshowTransitionDialog(),
          ),
          const SettingsDivider(),
          SettingsTileToggle(
            label: l.slideshowRandomPlay,
            value: SettingsService.getBool('slideshowRandomPlay'),
            onChanged: (v) async {
              await SettingsService.set('slideshowRandomPlay', v);
              setState(() {});
            },
          ),
          const SettingsDivider(),
          SettingsTileToggle(
            label: l.shakeClose,
            subtitle: l.shakeCloseDesc,
            value: SettingsService.getBool('shakeClose'),
            onChanged: (v) async {
              await SettingsService.set('shakeClose', v);
              setState(() {});
            },
          ),
          const SettingsDivider(),
          SettingsTileToggle(
            label: l.playVideoMode,
            subtitle: l.playVideoModeDesc,
            value: SettingsService.getBool('playVideoMode'),
            onChanged: (v) async {
              await SettingsService.set('playVideoMode', v);
              setState(() {});
            },
          ),
          const SettingsDivider(),
          _buildEncryptionModeSection(),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildEncryptionModeSection() {
    final l = AppLocalizations.of(context);
    final mode = SettingsService.getString('encryptionMode');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.selectEncryptionMode,
            style: AppTheme.appFont(
              color: AppTheme.onSurface,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l.encryptionModeDesc,
            style: AppTheme.appFont(
              color: AppTheme.onSurfaceVariant,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: _showEncryptionModeDialog,
            behavior: HitTestBehavior.opaque,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l.hiddenModeDesc,
                    style: AppTheme.appFont(
                      color: AppTheme.onSurfaceVariant,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ),
                Row(
                  children: [
                    Text(
                      mode,
                      style: AppTheme.appFont(
                        color: AppTheme.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.chevron_right,
                        color: AppTheme.onSurfaceVariant, size: 18),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l.folderRecommendation,
            style: AppTheme.appFont(
              color: AppTheme.onSurfaceVariant.withAlpha(140),
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ── Dialogs ─────────────────────────────────────────────────────────

  Future<void> _showThemeManagerDialog() async {
    final l = AppLocalizations.of(context);
    final themes = [
      _ThemeOption('Teal', const Color(0xFF44DDC1)),
      _ThemeOption('Blue', const Color(0xFF42A5F5)),
      _ThemeOption('Purple', const Color(0xFFB29BFF)),
      _ThemeOption('Orange', const Color(0xFFFF8A65)),
      _ThemeOption('Pink', const Color(0xFFEC407A)),
      _ThemeOption('Green', const Color(0xFF66BB6A)),
      _ThemeOption('Red', const Color(0xFFEF5350)),
      _ThemeOption('Amber', const Color(0xFFFFCA28)),
    ];
    final current = SettingsService.getString('themeColor');

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) {
        String selected = current;
        return StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            backgroundColor: AppTheme.surfaceContainerHigh,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: Text(
              l.themeManager,
              style: AppTheme.appFont(
                color: AppTheme.onSurface,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            content: Wrap(
              spacing: 16,
              runSpacing: 16,
              children: themes.map((t) {
                final isSelected = selected == t.name;
                return GestureDetector(
                  onTap: () =>
                      setDialogState(() => selected = t.name),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: t.color,
                          shape: BoxShape.circle,
                          border: isSelected
                              ? Border.all(color: Colors.white, width: 3)
                              : null,
                        ),
                        child: isSelected
                            ? const Icon(Icons.check,
                                color: Colors.white, size: 24)
                            : null,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        t.name,
                        style: AppTheme.appFont(
                          color: isSelected
                              ? t.color
                              : AppTheme.onSurfaceVariant,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l.cancel,
                    style: AppTheme.appFont(
                        color: AppTheme.onSurfaceVariant)),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, selected),
                child: Text(l.apply,
                    style: AppTheme.appFont(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        );
      },
    );

    if (result != null) {
      await SettingsService.set('themeColor', result);
      themeColorNotifier.value = result;
      if (mounted) {
        setState(() {});
      }
    }
  }

  Future<void> _showSlideshowIntervalDialog() async {
    final l = AppLocalizations.of(context);
    final intervals = [1, 2, 3, 5, 8, 10];
    int current = SettingsService.getInt('slideshowInterval');
    final result = await showRadioDialog<int>(
      context: context,
      title: l.slideshowInterval,
      items:
          intervals.map((i) => RadioItem(value: i, label: '$i ${l.sec}')).toList(),
      current: current,
    );
    if (result != null) {
      await SettingsService.set('slideshowInterval', result);
      setState(() {});
    }
  }

  Future<void> _showSlideshowTransitionDialog() async {
    final l = AppLocalizations.of(context);
    final options = [l.natural, l.fade, l.slide, l.zoom];
    String current = SettingsService.getString('slideshowTransition');
    final result = await showRadioDialog<String>(
      context: context,
      title: l.slideshowTransition,
      items: options.map((o) => RadioItem(value: o, label: o)).toList(),
      current: current,
    );
    if (result != null) {
      await SettingsService.set('slideshowTransition', result);
      setState(() {});
    }
  }

  Future<void> _showEncryptionModeDialog() async {
    final l = AppLocalizations.of(context);
    final options = [l.encryption, l.hidden, l.alwaysAsk];
    String current = SettingsService.getString('encryptionMode');
    final result = await showRadioDialog<String>(
      context: context,
      title: l.selectEncryptionMode,
      items: options.map((o) => RadioItem(value: o, label: o)).toList(),
      current: current,
    );
    if (result != null) {
      await SettingsService.set('encryptionMode', result);
      setState(() {});
    }
  }
}

class _ThemeOption {
  final String name;
  final Color color;
  const _ThemeOption(this.name, this.color);
}
