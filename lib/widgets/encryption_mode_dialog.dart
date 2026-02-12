import 'package:flutter/material.dart';

import 'package:calculator_vault/services/file_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';

class EncryptionModeDialog extends StatefulWidget {
  const EncryptionModeDialog({super.key});

  @override
  State<EncryptionModeDialog> createState() => _EncryptionModeDialogState();
}

class _EncryptionModeDialogState extends State<EncryptionModeDialog> {
  String _selectedMode = 'encryption';
  bool _rememberChoice = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        'Select an Encryption Mode',
        style: AppTheme.appFont(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppTheme.onSurface,
        ),
      ),
      contentPadding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Encryption option ──────────────────────────────────────────
          _ModeOption(
            icon: Icons.lock,
            label: 'Encryption',
            isSelected: _selectedMode == 'encryption',
            onTap: () => setState(() => _selectedMode = 'encryption'),
          ),
          const SizedBox(height: 10),

          // ── Hidden option ─────────────────────────────────────────────
          _ModeOption(
            icon: Icons.visibility_off,
            label: 'Hidden',
            isSelected: _selectedMode == 'hidden',
            onTap: () => setState(() => _selectedMode = 'hidden'),
          ),
          const SizedBox(height: 16),

          // ── Remember checkbox ─────────────────────────────────────────
          Row(
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: _rememberChoice,
                  activeColor: AppTheme.primary,
                  onChanged: (v) =>
                      setState(() => _rememberChoice = v ?? false),
                  side: BorderSide(color: AppTheme.onSurfaceVariant, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Remember my choice',
                style: AppTheme.appFont(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: AppTheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      actions: [
        // TIPS on the left
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () {
              FileService.showModeExplanation(context, _selectedMode);
            },
            child: Text(
              'TIPS',
              style: AppTheme.appFont(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.primary,
              ),
            ),
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'CANCEL',
                style: AppTheme.appFont(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: AppTheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(100),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                elevation: 0,
              ),
              onPressed: () => Navigator.of(context).pop(_selectedMode),
              child: Text(
                'OK',
                style: AppTheme.appFont(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ── Single mode option row ───────────────────────────────────────────────
class _ModeOption extends StatelessWidget {
  const _ModeOption({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: isSelected
                ? AppTheme.primary.withAlpha(25)
                : AppTheme.surfaceContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 22,
                color: isSelected
                    ? AppTheme.primary
                    : AppTheme.onSurfaceVariant,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: AppTheme.appFont(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: isSelected
                        ? AppTheme.primary
                        : AppTheme.onSurface,
                  ),
                ),
              ),
              Radio<bool>(
                value: true,
                groupValue: isSelected ? true : null,
                activeColor: AppTheme.primary,
                onChanged: (_) => onTap(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
