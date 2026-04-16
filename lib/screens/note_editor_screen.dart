import 'package:flutter/material.dart';
import 'package:google_ads_kit/google_ads_kit.dart';

import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/services/analytics_service.dart';
import 'package:calculator_vault/services/file_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';

class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({super.key, this.note});

  /// Pass an existing note to edit; null for create mode.
  final VaultNote? note;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late final FocusNode _titleFocus;
  late final FocusNode _contentFocus;
  final NativeAdController _nativeAdController = NativeAdController(templateType: TemplateType.small);

  bool get _isEditMode => widget.note != null;

  String _initialTitle = '';
  String _initialContent = '';

  bool get _hasChanges =>
      _titleController.text != _initialTitle ||
      _contentController.text != _initialContent;

  @override
  void initState() {
    super.initState();
    AnalyticsService.instance.logScreenView(
      widget.note == null ? 'note_editor_new' : 'note_editor_edit',
    );
    _nativeAdController.load();
    _initialTitle = widget.note?.title ?? '';
    _initialContent = widget.note?.content ?? '';

    _titleController = TextEditingController(text: _initialTitle);
    _contentController = TextEditingController(text: _initialContent);
    _titleFocus = FocusNode();
    _contentFocus = FocusNode();

    // Auto-focus title for new notes
    if (!_isEditMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _titleFocus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _nativeAdController.dispose();
    _titleController.dispose();
    _contentController.dispose();
    _titleFocus.dispose();
    _contentFocus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l.titleCannotBeEmpty,
            style: AppTheme.appFont(color: AppTheme.onSurface),
          ),
          backgroundColor: AppTheme.surfaceContainerHigh,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      _titleFocus.requestFocus();
      return;
    }

    if (_isEditMode) {
      await FileService.updateNote(widget.note!.id, title, content);
    } else {
      await FileService.createNote(title, content);
    }

    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          l.deleteNote,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          l.noteToRecycleBin,
          style: AppTheme.appFont(
            color: AppTheme.onSurfaceVariant,
            fontSize: 14,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              l.cancel,
              style: AppTheme.appFont(color: AppTheme.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l.delete,
              style: AppTheme.appFont(color: AppTheme.error),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      FileService.deleteNote(widget.note!.id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    }
  }

  Future<bool> _onWillPop() async {
    if (!_hasChanges) return true;

    final l = AppLocalizations.of(context);
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          l.discardChanges,
          style: AppTheme.appFont(
            color: AppTheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          l.unsavedChangesMsg,
          style: AppTheme.appFont(
            color: AppTheme.onSurfaceVariant,
            fontSize: 14,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              l.keepEditing,
              style: AppTheme.appFont(color: AppTheme.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l.discard,
              style: AppTheme.appFont(color: AppTheme.error),
            ),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final l = AppLocalizations.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.surface,
        appBar: AppBar(
          backgroundColor: AppTheme.surface,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: AppTheme.onSurface),
            onPressed: () async {
              final shouldPop = await _onWillPop();
              if (shouldPop && mounted) {
                Navigator.of(context).pop();
              }
            },
          ),
          title: Text(
            _isEditMode ? l.editNote : l.newNote,
            style: AppTheme.appFont(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppTheme.primary,
            ),
          ),
          actions: [
            if (_isEditMode)
              IconButton(
                icon: Icon(Icons.delete_outline, color: AppTheme.error),
                onPressed: _delete,
                tooltip: l.delete,
              ),
            IconButton(
              icon: Icon(Icons.check, color: AppTheme.primary),
              onPressed: _save,
              tooltip: l.save,
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Column(
                  children: [
                    // Title field
                    TextField(
                      controller: _titleController,
                      focusNode: _titleFocus,
                      style: AppTheme.appFont(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.onSurface,
                      ),
                      decoration: InputDecoration(
                        hintText: l.titleHint,
                        hintStyle: AppTheme.appFont(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.onSurfaceVariant,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                      onSubmitted: (_) => _contentFocus.requestFocus(),
                    ),
                    Divider(
                      color: AppTheme.outlineVariant,
                      height: 1,
                      thickness: 0.5,
                    ),
                    const SizedBox(height: 8),
                    // Content field
                    Expanded(
                      child: TextField(
                        controller: _contentController,
                        focusNode: _contentFocus,
                        style: AppTheme.appFont(
                          fontSize: 15,
                          fontWeight: FontWeight.w400,
                          color: AppTheme.onSurface,
                          height: 1.6,
                        ),
                        decoration: InputDecoration(
                          hintText: l.startWriting,
                          hintStyle: AppTheme.appFont(
                            fontSize: 15,
                            fontWeight: FontWeight.w400,
                            color: AppTheme.onSurfaceVariant,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          contentPadding: EdgeInsets.zero,
                        ),
                        maxLines: null,
                        expands: true,
                        textAlignVertical: TextAlignVertical.top,
                        textCapitalization: TextCapitalization.sentences,
                        keyboardType: TextInputType.multiline,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            NativeAdWidget(
              controller: _nativeAdController,
              collapsible: false,
            ),
          ],
        ),
      ),
    );
  }
}
