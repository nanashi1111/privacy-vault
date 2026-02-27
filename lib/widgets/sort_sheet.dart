import 'package:flutter/material.dart';

import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/services/file_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';

// ── Shared enums ─────────────────────────────────────────────────────────────

enum SortField { addedTime, createdTime, name, size, type }

enum SortDirection { ascending, descending }

// ── Sort helper ──────────────────────────────────────────────────────────────

/// Sorts a list of [VaultFile] in place according to [field] and [direction].
void sortVaultFiles(
  List<VaultFile> files,
  SortField field,
  SortDirection direction,
) {
  files.sort((a, b) {
    int cmp;
    switch (field) {
      case SortField.addedTime:
        cmp = a.addedAt.compareTo(b.addedAt);
      case SortField.createdTime:
        cmp = a.addedAt.compareTo(b.addedAt);
      case SortField.name:
        cmp = a.originalName.toLowerCase().compareTo(b.originalName.toLowerCase());
      case SortField.size:
        cmp = a.sizeBytes.compareTo(b.sizeBytes);
      case SortField.type:
        final extA = a.originalName.split('.').last.toLowerCase();
        final extB = b.originalName.split('.').last.toLowerCase();
        cmp = extA.compareTo(extB);
    }
    return direction == SortDirection.ascending ? cmp : -cmp;
  });
}

// ── Sort dialog ──────────────────────────────────────────────────────────────

/// Shows a centered sort dialog. Calls [onChanged] whenever the user picks a
/// new field / direction, so the caller can `setState`.
void showSortSheet({
  required BuildContext context,
  required SortField currentField,
  required SortDirection currentDirection,
  required void Function(SortField field, SortDirection direction) onChanged,
}) {
  showDialog(
    context: context,
    builder: (ctx) {
      SortField field = currentField;
      SortDirection direction = currentDirection;

      return StatefulBuilder(
        builder: (ctx, setDialogState) {
          void select(SortField f, SortDirection d) {
            field = f;
            direction = d;
            onChanged(f, d);
            setDialogState(() {});
          }

          Widget sortOption(
            String label,
            SortField f,
            String ascLabel,
            String descLabel,
          ) {
            final isActive = field == f;
            final isAsc = direction == SortDirection.ascending;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                  child: Text(
                    label,
                    style: AppTheme.appFont(
                      color: isActive ? AppTheme.primary : AppTheme.onSurface,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                _SortDirectionTile(
                  label: ascLabel,
                  icon: Icons.arrow_upward,
                  isActive: isActive && isAsc,
                  onTap: () => select(f, SortDirection.ascending),
                ),
                _SortDirectionTile(
                  label: descLabel,
                  icon: Icons.arrow_downward,
                  isActive: isActive && !isAsc,
                  onTap: () => select(f, SortDirection.descending),
                ),
              ],
            );
          }

          final l = AppLocalizations.of(ctx);

          return AlertDialog(
            backgroundColor: AppTheme.surfaceContainerHigh,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            titlePadding: const EdgeInsets.only(top: 20),
            contentPadding: const EdgeInsets.only(top: 8, bottom: 12),
            title: Text(
              l.sort,
              style: AppTheme.appFont(
                color: AppTheme.onSurface,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  sortOption('Added time', SortField.addedTime,
                      'Oldest \u2192 Newest', 'Newest \u2192 Oldest'),
                  sortOption('Created time', SortField.createdTime,
                      'Oldest \u2192 Newest', 'Newest \u2192 Oldest'),
                  sortOption('Name', SortField.name,
                      'A \u2192 Z', 'Z \u2192 A'),
                  sortOption('Size', SortField.size,
                      'Small \u2192 Large', 'Large \u2192 Small'),
                  _SortDirectionTile(
                    label: 'Type',
                    icon: field == SortField.type
                        ? (direction == SortDirection.ascending
                            ? Icons.arrow_upward
                            : Icons.arrow_downward)
                        : Icons.swap_vert,
                    isActive: field == SortField.type,
                    onTap: () {
                      if (field == SortField.type) {
                        select(
                          SortField.type,
                          direction == SortDirection.ascending
                              ? SortDirection.descending
                              : SortDirection.ascending,
                        );
                      } else {
                        select(SortField.type, SortDirection.ascending);
                      }
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  l.ok,
                  style: AppTheme.appFont(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          );
        },
      );
    },
  );
}

// ── Sort direction tile ──────────────────────────────────────────────────────

class _SortDirectionTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;

  const _SortDirectionTile({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      visualDensity: const VisualDensity(vertical: -2),
      leading: Icon(
        icon,
        size: 18,
        color: isActive ? AppTheme.primary : AppTheme.onSurfaceVariant,
      ),
      title: Text(
        label,
        style: AppTheme.appFont(
          color: isActive ? AppTheme.primary : AppTheme.onSurface,
          fontSize: 13,
          fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
      trailing: isActive
          ? Icon(Icons.check, size: 18, color: AppTheme.primary)
          : null,
      onTap: onTap,
    );
  }
}
