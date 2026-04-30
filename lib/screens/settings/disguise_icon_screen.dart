import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/services/settings_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';
import 'settings_widgets.dart';

/// Calculator style presets — each defines the operator column color,
/// equals button color, and a mini-preview appearance.
class CalcStyle {
  final String name;
  final Color operatorBg;
  final Color equalsBg;
  final Color equalsText;
  final Color previewSymbolColor;

  const CalcStyle({
    required this.name,
    required this.operatorBg,
    required this.equalsBg,
    required this.equalsText,
    required this.previewSymbolColor,
  });

  static const List<CalcStyle> all = [
    CalcStyle(
      name: 'Classic',
      operatorBg: Color(0xFF00BFA5),
      equalsBg: Color(0xFF44DDC1),
      equalsText: Color(0xFF131313),
      previewSymbolColor: Color(0xFFFF9800),
    ),
    CalcStyle(
      name: 'Ocean',
      operatorBg: Color(0xFF1565C0),
      equalsBg: Color(0xFF42A5F5),
      equalsText: Colors.white,
      previewSymbolColor: Color(0xFF42A5F5),
    ),
    CalcStyle(
      name: 'Sunset',
      operatorBg: Color(0xFFE65100),
      equalsBg: Color(0xFFFF9800),
      equalsText: Colors.white,
      previewSymbolColor: Color(0xFFFF9800),
    ),
    CalcStyle(
      name: 'Berry',
      operatorBg: Color(0xFF7B1FA2),
      equalsBg: Color(0xFFBA68C8),
      equalsText: Colors.white,
      previewSymbolColor: Color(0xFFBA68C8),
    ),
    CalcStyle(
      name: 'Rose',
      operatorBg: Color(0xFFC2185B),
      equalsBg: Color(0xFFEC407A),
      equalsText: Colors.white,
      previewSymbolColor: Color(0xFFEC407A),
    ),
    CalcStyle(
      name: 'Forest',
      operatorBg: Color(0xFF2E7D32),
      equalsBg: Color(0xFF66BB6A),
      equalsText: Colors.white,
      previewSymbolColor: Color(0xFF66BB6A),
    ),
    CalcStyle(
      name: 'Midnight',
      operatorBg: Color(0xFF263238),
      equalsBg: Color(0xFF546E7A),
      equalsText: Colors.white,
      previewSymbolColor: Color(0xFF78909C),
    ),
    CalcStyle(
      name: 'Crimson',
      operatorBg: Color(0xFFB71C1C),
      equalsBg: Color(0xFFEF5350),
      equalsText: Colors.white,
      previewSymbolColor: Color(0xFFEF5350),
    ),
    CalcStyle(
      name: 'Amber',
      operatorBg: Color(0xFFF57F17),
      equalsBg: Color(0xFFFFCA28),
      equalsText: Color(0xFF131313),
      previewSymbolColor: Color(0xFFFFCA28),
    ),
    CalcStyle(
      name: 'Slate',
      operatorBg: Color(0xFF37474F),
      equalsBg: Color(0xFF90A4AE),
      equalsText: Color(0xFF131313),
      previewSymbolColor: Color(0xFF90A4AE),
    ),
    CalcStyle(
      name: 'Coral',
      operatorBg: Color(0xFFD84315),
      equalsBg: Color(0xFFFF8A65),
      equalsText: Colors.white,
      previewSymbolColor: Color(0xFFFF8A65),
    ),
    CalcStyle(
      name: 'Indigo',
      operatorBg: Color(0xFF283593),
      equalsBg: Color(0xFF5C6BC0),
      equalsText: Colors.white,
      previewSymbolColor: Color(0xFF5C6BC0),
    ),
  ];

  static CalcStyle current() {
    final name = SettingsService.getString('calculatorStyle');
    return all.firstWhere(
      (s) => s.name == name,
      orElse: () => all.first,
    );
  }
}

/// Launcher icon presets — each defines a disguise icon for the app on the
/// home screen (activity-alias on Android, alternate icon on iOS).
class LauncherIcon {
  final String id;       // matches activity-alias / alternate icon name
  final String label;
  final IconData icon;
  final Color bgColor;
  final Color fgColor;

  const LauncherIcon({
    required this.id,
    required this.label,
    required this.icon,
    required this.bgColor,
    required this.fgColor,
  });

  static const List<LauncherIcon> all = [
    LauncherIcon(
      id: 'calculator',
      label: 'Calculator',
      icon: Icons.calculate_outlined,
      bgColor: Color(0xFF1E1E1E),
      fgColor: Color(0xFF44DDC1),
    ),
    LauncherIcon(
      id: 'calc_blue',
      label: 'Calc Blue',
      icon: Icons.calculate_rounded,
      bgColor: Color(0xFF0D2137),
      fgColor: Color(0xFF42A5F5),
    ),
    LauncherIcon(
      id: 'calc_orange',
      label: 'Calc Orange',
      icon: Icons.calculate,
      bgColor: Color(0xFF2A1800),
      fgColor: Color(0xFFFF9800),
    ),
    LauncherIcon(
      id: 'calc_purple',
      label: 'Calc Purple',
      icon: Icons.calculate_outlined,
      bgColor: Color(0xFF1A0A2E),
      fgColor: Color(0xFFBA68C8),
    ),
    LauncherIcon(
      id: 'calc_red',
      label: 'Calc Red',
      icon: Icons.calculate_rounded,
      bgColor: Color(0xFF2A0A0A),
      fgColor: Color(0xFFEF5350),
    ),
    LauncherIcon(
      id: 'calc_green',
      label: 'Calc Green',
      icon: Icons.calculate,
      bgColor: Color(0xFF0A2A0A),
      fgColor: Color(0xFF66BB6A),
    ),
    LauncherIcon(
      id: 'calc_amber',
      label: 'Calc Amber',
      icon: Icons.calculate_outlined,
      bgColor: Color(0xFF2A2200),
      fgColor: Color(0xFFFFCA28),
    ),
    LauncherIcon(
      id: 'calc_slate',
      label: 'Calc Slate',
      icon: Icons.calculate_rounded,
      bgColor: Color(0xFF1E2A30),
      fgColor: Color(0xFF90A4AE),
    ),
  ];

  /// Platform channel for changing launcher icon.
  static const _channel = MethodChannel('com.calculator.vault/icon');

  /// Change the launcher icon to the given [iconId].
  /// On Android, this enables/disables activity-aliases.
  /// On iOS, this sets the alternate icon.
  static Future<bool> setIcon(String iconId) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'setIcon',
        {'iconId': iconId},
      );
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static LauncherIcon current() {
    final id = SettingsService.getString('launcherIcon');
    return all.firstWhere(
      (i) => i.id == id,
      orElse: () => all.first,
    );
  }
}

class DisguiseIconScreen extends StatefulWidget {
  const DisguiseIconScreen({super.key});

  @override
  State<DisguiseIconScreen> createState() => _DisguiseIconScreenState();
}

class _DisguiseIconScreenState extends State<DisguiseIconScreen> {
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final l = AppLocalizations.of(context);
    final currentStyle = CalcStyle.current();
    final currentIcon = LauncherIcon.current();

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        backgroundColor: AppTheme.surface,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          l.disguiseIcon,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: ListView(
        children: [
          // ── Change App Launcher Icon ──────────────────────────────────
          GestureDetector(
            onTap: _showLauncherIconDialog,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.changeAppIcon,
                          style: AppTheme.appFont(
                            color: AppTheme.onSurface,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          l.chooseAppIcon,
                          style: AppTheme.appFont(
                            color: AppTheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Current launcher icon preview
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: currentIcon.bgColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      currentIcon.icon,
                      color: currentIcon.fgColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right,
                      color: AppTheme.onSurfaceVariant, size: 18),
                ],
              ),
            ),
          ),
          const SettingsDivider(),

          // ── Change Calculator Style ──────────────────────────────────
          GestureDetector(
            onTap: _showIconSelectionDialog,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.changeCalculatorIcon,
                          style: AppTheme.appFont(
                            color: AppTheme.onSurface,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          l.chooseCalculatorIcon,
                          style: AppTheme.appFont(
                            color: AppTheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Calculator icon preview
                  _CalcIconPreview(style: currentStyle, size: 44),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right,
                      color: AppTheme.onSurfaceVariant, size: 18),
                ],
              ),
            ),
          ),
          const SettingsDivider(),

          // Press the "=" button to unlock
          GestureDetector(
            onTap: _showEqualsModeDialog,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.pressEqualsToUnlock,
                    style: AppTheme.appFont(
                      color: AppTheme.onSurface,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l.equalsUnlockDesc,
                          style: AppTheme.appFont(
                            color: AppTheme.onSurfaceVariant,
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        children: [
                          Text(
                            SettingsService.getString('equalsMode'),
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
                ],
              ),
            ),
          ),
          const SettingsDivider(),

          // Fingerprint Unlock
          SettingsTileToggle(
            label: l.fingerprintUnlock,
            subtitle: l.fingerprintUnlockDesc,
            value: SettingsService.getBool('fingerprintUnlock'),
            onChanged: (v) async {
              await SettingsService.set('fingerprintUnlock', v);
              setState(() {});
              if (v && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(l.fingerprintEnabled),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  // ── Launcher icon selection dialog ──────────────────────────────────

  Future<void> _showLauncherIconDialog() async {
    final l = AppLocalizations.of(context);
    final current = SettingsService.getString('launcherIcon');

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) {
        String selected = current.isEmpty ? 'calculator' : current;
        return StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            backgroundColor: AppTheme.surfaceContainerHigh,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: Text(
              l.changeAppIcon,
              style: AppTheme.appFont(
                color: AppTheme.onSurface,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: GridView.builder(
                shrinkWrap: true,
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: 0.75,
                ),
                itemCount: LauncherIcon.all.length,
                itemBuilder: (context, index) {
                  final icon = LauncherIcon.all[index];
                  final isSelected = selected == icon.id;
                  return GestureDetector(
                    onTap: () =>
                        setDialogState(() => selected = icon.id),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: icon.bgColor,
                            borderRadius: BorderRadius.circular(12),
                            border: isSelected
                                ? Border.all(
                                    color: AppTheme.primary, width: 2.5)
                                : Border.all(
                                    color: AppTheme.outlineVariant,
                                    width: 1),
                          ),
                          child: Icon(
                            icon.icon,
                            color: icon.fgColor,
                            size: 26,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          icon.label,
                          style: AppTheme.appFont(
                            color: isSelected
                                ? AppTheme.primary
                                : AppTheme.onSurfaceVariant,
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  );
                },
              ),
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

    if (result != null && mounted) {
      await SettingsService.set('launcherIcon', result);
      final success = await LauncherIcon.setIcon(result);
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success ? l.appIconChanged : l.restartToApply,
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  // ── Calculator style selection dialog ───────────────────────────────

  Future<void> _showIconSelectionDialog() async {
    final l = AppLocalizations.of(context);
    final current = SettingsService.getString('calculatorStyle');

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
              l.chooseCalcStyle,
              style: AppTheme.appFont(
                color: AppTheme.onSurface,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: GridView.builder(
                shrinkWrap: true,
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: 0.75,
                ),
                itemCount: CalcStyle.all.length,
                itemBuilder: (context, index) {
                  final style = CalcStyle.all[index];
                  final isSelected = selected == style.name;
                  return GestureDetector(
                    onTap: () =>
                        setDialogState(() => selected = style.name),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: isSelected
                                ? Border.all(
                                    color: AppTheme.primary, width: 2.5)
                                : Border.all(
                                    color: AppTheme.outlineVariant,
                                    width: 1),
                          ),
                          padding: const EdgeInsets.all(4),
                          child: _CalcIconPreview(
                              style: style, size: 56),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          style.name,
                          style: AppTheme.appFont(
                            color: isSelected
                                ? AppTheme.primary
                                : AppTheme.onSurfaceVariant,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  );
                },
              ),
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
      await SettingsService.set('calculatorStyle', result);
      if (mounted) setState(() {});
    }
  }

  Future<void> _showEqualsModeDialog() async {
    final l = AppLocalizations.of(context);
    final options = [
      RadioItem(value: l.shortPress, label: l.shortPress),
      RadioItem(value: l.longPress, label: l.longPress),
    ];
    final current = SettingsService.getString('equalsMode');
    final result = await showRadioDialog<String>(
      context: context,
      title: l.pressEqualsToUnlock,
      items: options,
      current: current,
    );
    if (result != null) {
      await SettingsService.set('equalsMode', result);
      setState(() {});
    }
  }
}

/// Mini calculator icon preview widget.
class _CalcIconPreview extends StatelessWidget {
  final CalcStyle style;
  final double size;

  const _CalcIconPreview({required this.style, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(size * 0.18),
      ),
      child: Row(
        children: [
          // Number pad area
          Expanded(
            flex: 3,
            child: Padding(
              padding: EdgeInsets.all(size * 0.08),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Row of dots representing number buttons
                  for (int r = 0; r < 3; r++) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(3, (_) {
                        return Container(
                          width: size * 0.1,
                          height: size * 0.1,
                          decoration: BoxDecoration(
                            color: AppTheme.onSurfaceVariant.withAlpha(60),
                            shape: BoxShape.circle,
                          ),
                        );
                      }),
                    ),
                    SizedBox(height: size * 0.04),
                  ],
                  // Equals button at bottom
                  Container(
                    height: size * 0.12,
                    margin: EdgeInsets.symmetric(horizontal: size * 0.04),
                    decoration: BoxDecoration(
                      color: style.equalsBg,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Operator column
          Container(
            width: size * 0.22,
            decoration: BoxDecoration(
              color: style.operatorBg,
              borderRadius: BorderRadius.only(
                topRight: Radius.circular(size * 0.18),
                bottomRight: Radius.circular(size * 0.18),
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Text('+', style: TextStyle(
                    color: Colors.white, fontSize: size * 0.16,
                    fontWeight: FontWeight.w700)),
                Text('\u2212', style: TextStyle(
                    color: Colors.white, fontSize: size * 0.16,
                    fontWeight: FontWeight.w700)),
                Text('\u00d7', style: TextStyle(
                    color: Colors.white, fontSize: size * 0.16,
                    fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
