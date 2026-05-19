import 'package:flutter/material.dart';

import 'package:calculator_vault/theme/app_theme.dart';

// ── Flat tile with navigation chevron ────────────────────────────────────

class SettingsTileNav extends StatelessWidget {
  final String label;
  final String? subtitle;
  final String? trailing;
  final VoidCallback onTap;

  const SettingsTileNav({
    super.key,
    required this.label,
    this.subtitle,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTheme.appFont(
                      color: AppTheme.onSurface,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle!,
                      style: AppTheme.appFont(
                        color: AppTheme.onSurfaceVariant,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              Text(
                trailing!,
                style: AppTheme.appFont(
                  color: AppTheme.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
              const SizedBox(width: 4),
            ],
            Icon(Icons.chevron_right,
                color: AppTheme.onSurfaceVariant, size: 20),
          ],
        ),
      ),
    );
  }
}

// ── Flat tile with switch toggle ─────────────────────────────────────────

class SettingsTileToggle extends StatelessWidget {
  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const SettingsTileToggle({
    super.key,
    required this.label,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTheme.appFont(
                      color: AppTheme.onSurface,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle!,
                      style: AppTheme.appFont(
                        color: AppTheme.onSurfaceVariant,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: AppTheme.primary,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Thin divider ─────────────────────────────────────────────────────────

class SettingsDivider extends StatelessWidget {
  const SettingsDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 0.5,
      color: AppTheme.outlineVariant,
      indent: 16,
      endIndent: 16,
    );
  }
}

// ── Generic radio dialog ─────────────────────────────────────────────────

class RadioItem<T> {
  final T value;
  final String label;
  const RadioItem({required this.value, required this.label});
}

Future<T?> showRadioDialog<T>({
  required BuildContext context,
  required String title,
  required List<RadioItem<T>> items,
  required T current,
}) {
  T selected = current;
  return showDialog<T>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          title,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        contentPadding: const EdgeInsets.fromLTRB(0, 16, 0, 0),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: items.map((item) {
            final isSelected = selected == item.value;
            return InkWell(
              onTap: () => setDialogState(() => selected = item.value),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.primary
                              : AppTheme.onSurfaceVariant,
                          width: 2,
                        ),
                      ),
                      child: isSelected
                          ? Center(
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppTheme.primary,
                                ),
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        item.label,
                        style: AppTheme.appFont(
                          color: AppTheme.onSurface,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, selected),
            child: Text(
              'OK',
              style: AppTheme.appFont(
                color: AppTheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
