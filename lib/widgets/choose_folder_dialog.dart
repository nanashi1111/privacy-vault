import 'package:flutter/material.dart';

import 'package:calculator_vault/services/file_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';

class ChooseFolderDialog extends StatefulWidget {
  const ChooseFolderDialog({super.key});

  @override
  State<ChooseFolderDialog> createState() => _ChooseFolderDialogState();
}

class _ChooseFolderDialogState extends State<ChooseFolderDialog> {
  String _selected = 'Pictures';

  List<_FolderOption> get _options {
    final opts = <_FolderOption>[
      const _FolderOption(key: 'New Folder', icon: Icons.create_new_folder, label: 'New Folder'),
    ];

    // Add default folders and their subfolders
    void addFolderWithSubs(String folder, IconData icon) {
      opts.add(_FolderOption(key: folder, icon: icon, label: folder));
      for (final sub in _getAllSubfoldersRecursive(folder)) {
        final depth = '/'.allMatches(sub).length;
        final indent = '\u00A0\u00A0\u00A0\u00A0' * depth; // non-breaking spaces
        opts.add(_FolderOption(
          key: sub,
          icon: Icons.folder,
          label: '$indent${FileService.getFolderDisplayName(sub)}',
        ));
      }
    }

    addFolderWithSubs('Pictures', Icons.image);
    addFolderWithSubs('Videos', Icons.movie);
    addFolderWithSubs('Files', Icons.article);

    // Add top-level custom folders and their subfolders
    for (final folder in FileService.getCustomFolders()) {
      if (folder.contains('/')) continue; // skip subfolders, handled below their parent
      opts.add(_FolderOption(key: folder, icon: Icons.folder, label: folder));
      for (final sub in _getAllSubfoldersRecursive(folder)) {
        final depth = '/'.allMatches(sub).length -
            '/'.allMatches(folder).length;
        final indent = '\u00A0\u00A0\u00A0\u00A0' * depth;
        opts.add(_FolderOption(
          key: sub,
          icon: Icons.folder,
          label: '$indent${FileService.getFolderDisplayName(sub)}',
        ));
      }
    }

    return opts;
  }

  /// Recursively collect all subfolders under [parent], depth-first.
  List<String> _getAllSubfoldersRecursive(String parent) {
    final result = <String>[];
    for (final sub in FileService.getSubfolders(parent)) {
      result.add(sub);
      result.addAll(_getAllSubfoldersRecursive(sub));
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        'Please choose one folder',
        style: AppTheme.appFont(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppTheme.onSurface,
        ),
      ),
      contentPadding: const EdgeInsets.fromLTRB(8, 20, 8, 0),
      content: SingleChildScrollView(
        child: Column(
        mainAxisSize: MainAxisSize.min,
        children: _options.map((opt) {
          final isSelected = _selected == opt.key;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 8),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => setState(() => _selected = opt.key),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? AppTheme.primary.withAlpha(100)
                          : AppTheme.outlineVariant,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        opt.icon,
                        size: 22,
                        color: isSelected
                            ? AppTheme.primary
                            : AppTheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          opt.label,
                          style: AppTheme.appFont(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: isSelected
                                ? AppTheme.primary
                                : AppTheme.onSurface,
                          ),
                        ),
                      ),
                      Radio<String>(
                        value: opt.key,
                        groupValue: _selected,
                        activeColor: AppTheme.primary,
                        onChanged: (v) => setState(() => _selected = v!),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),),
      actionsPadding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'CANCEL',
            style: AppTheme.appFont(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.primary,
            ),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_selected),
          child: Text(
            'OK',
            style: AppTheme.appFont(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.primary,
            ),
          ),
        ),
      ],
    );
  }
}

class _FolderOption {
  const _FolderOption({
    required this.key,
    required this.icon,
    required this.label,
  });
  final String key;
  final IconData icon;
  final String label;
}
