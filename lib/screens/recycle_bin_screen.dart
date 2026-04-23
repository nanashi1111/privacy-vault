import 'package:flutter/material.dart';
import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/services/analytics_service.dart';
import 'package:calculator_vault/services/file_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';
import 'package:calculator_vault/widgets/app_scaffold.dart';

class RecycleBinScreen extends StatefulWidget {
  const RecycleBinScreen({super.key});

  @override
  State<RecycleBinScreen> createState() => _RecycleBinScreenState();
}

class _RecycleBinScreenState extends State<RecycleBinScreen> {
  List<VaultFile> _deletedFiles = [];
  List<VaultNote> _deletedNotes = [];

  @override
  void initState() {
    super.initState();
    AnalyticsService.instance.logScreenView('recycle_bin');
    _refresh();
    FileService.dataVersion.addListener(_onDataChanged);
  }

  @override
  void dispose() {
    FileService.dataVersion.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) _refresh();
  }

  void _refresh() {
    setState(() {
      _deletedFiles = FileService.getRecycleBinFiles();
      _deletedNotes = FileService.getDeletedNotes();
    });
  }

  bool get _isEmpty => _deletedFiles.isEmpty && _deletedNotes.isEmpty;

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  // ── Actions ───────────────────────────────────────────────────────────

  void _restoreFile(VaultFile file) {
    // Optimistic: update UI instantly, persist in background
    FileService.restoreFile(file);
    _refresh();
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l.fileRestoredTo(file.folder)),
        backgroundColor: AppTheme.surfaceContainerHigh,
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: l.undo,
          textColor: AppTheme.primary,
          onPressed: () {
            FileService.removeFile(file);
            _refresh();
          },
        ),
      ),
    );
  }

  void _permanentlyDeleteFile(VaultFile file) {
    FileService.permanentlyDeleteFile(file);
    _refresh();
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l.permanentlyDeleted),
        backgroundColor: AppTheme.surfaceContainerHigh,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _restoreNote(VaultNote note) {
    FileService.restoreNote(note.id);
    _refresh();
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l.noteRestored),
        backgroundColor: AppTheme.surfaceContainerHigh,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _permanentlyDeleteNote(VaultNote note) {
    FileService.permanentlyDeleteNote(note.id);
    _refresh();
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l.permanentlyDeleted),
        backgroundColor: AppTheme.surfaceContainerHigh,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _emptyBin() async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceContainer,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          l.emptyRecycleBin,
          style: AppTheme.appFont(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppTheme.onSurface,
          ),
        ),
        content: Text(
          l.emptyBinWarning,
          style: AppTheme.appFont(
            fontSize: 14,
            color: AppTheme.onSurfaceVariant,
            height: 1.45,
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
              l.deleteAll,
              style: AppTheme.appFont(color: AppTheme.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    FileService.emptyRecycleBin();
    _refresh();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l.recycleBinEmptied),
        backgroundColor: AppTheme.surfaceContainerHigh,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ── Bottom sheet for item options ─────────────────────────────────────

  void _showFileOptions(VaultFile file) {
    final l = AppLocalizations.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Material(
        color: AppTheme.surfaceContainer,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.onSurfaceVariant.withAlpha(60),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Text(
                    file.originalName,
                    style: AppTheme.appFont(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 4),
                ListTile(
                  leading: Icon(Icons.restore, color: AppTheme.primary),
                  title: Text(
                    l.restore,
                    style: AppTheme.appFont(color: AppTheme.onSurface),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _restoreFile(file);
                  },
                ),
                ListTile(
                  leading: Icon(Icons.delete_forever, color: AppTheme.error),
                  title: Text(
                    l.delete,
                    style: AppTheme.appFont(color: AppTheme.error),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _permanentlyDeleteFile(file);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showNoteOptions(VaultNote note) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Material(
        color: AppTheme.surfaceContainer,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.onSurfaceVariant.withAlpha(60),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Text(
                    note.title,
                    style: AppTheme.appFont(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 4),
                ListTile(
                  leading: Icon(Icons.restore, color: AppTheme.primary),
                  title: Text(
                    AppLocalizations.of(ctx).restore,
                    style: AppTheme.appFont(color: AppTheme.onSurface),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _restoreNote(note);
                  },
                ),
                ListTile(
                  leading: Icon(Icons.delete_forever, color: AppTheme.error),
                  title: Text(
                    AppLocalizations.of(ctx).permanentlyDeleted,
                    style: AppTheme.appFont(color: AppTheme.error),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _permanentlyDeleteNote(note);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final l = AppLocalizations.of(context);
    return AppScaffold(
      title: l.recycleBin,
      actions: [
        if (!_isEmpty)
          IconButton(
            icon: Icon(Icons.delete_sweep, color: AppTheme.onSurface),
            tooltip: l.emptyRecycleBin,
            onPressed: _emptyBin,
          ),
      ],
      body: Column(
        children: [
          // ── Notice banner ───────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.surfaceContainer,
                borderRadius: BorderRadius.circular(12),
                border: Border(
                  left: BorderSide(
                    color: AppTheme.primary,
                    width: 3.5,
                  ),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 20,
                    color: AppTheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l.autoDeleteWarning,
                      style: AppTheme.appFont(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: AppTheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Content ─────────────────────────────────────────────────
          Expanded(
            child: _isEmpty ? _buildEmptyState() : _buildList(),
          ),

        ],
      ),
    );
  }

  // ── Empty state ─────────────────────────────────────────────────────

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.surfaceContainer,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withAlpha(15),
                  blurRadius: 40,
                  spreadRadius: 8,
                ),
              ],
            ),
            child: Icon(
              Icons.delete_outline,
              size: 52,
              color: AppTheme.onSurfaceVariant.withAlpha(60),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            AppLocalizations.of(context).recycleBinEmpty,
            style: AppTheme.appFont(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppTheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppLocalizations.of(context).deletedFilesAppearHere,
            style: AppTheme.appFont(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: AppTheme.onSurfaceVariant.withAlpha(150),
            ),
          ),
        ],
      ),
    );
  }

  // ── List with sections ──────────────────────────────────────────────

  Widget _buildList() {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        if (_deletedFiles.isNotEmpty) ...[
          _buildSectionHeader(AppLocalizations.of(context).files),
          ..._deletedFiles.map(_buildFileTile),
        ],
        if (_deletedNotes.isNotEmpty) ...[
          _buildSectionHeader(AppLocalizations.of(context).notes),
          ..._deletedNotes.map(_buildNoteTile),
        ],
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Text(
        title,
        style: AppTheme.appFont(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppTheme.primary,
          letterSpacing: 0.6,
        ),
      ),
    );
  }

  // ── File tile ───────────────────────────────────────────────────────

  Widget _buildFileTile(VaultFile file) {
    return Dismissible(
      key: ValueKey('file_${file.id}'),
      background: _buildSwipeBackground(
        alignment: Alignment.centerLeft,
        color: const Color(0xFF2E7D32),
        icon: Icons.restore,
      ),
      secondaryBackground: _buildSwipeBackground(
        alignment: Alignment.centerRight,
        color: AppTheme.error,
        icon: Icons.delete_forever,
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          _restoreFile(file);
        } else {
          _permanentlyDeleteFile(file);
        }
        return false;
      },
      child: ListTile(
        onTap: () => _showFileOptions(file),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppTheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(file.icon, color: AppTheme.primary, size: 22),
        ),
        title: Text(
          file.originalName,
          style: AppTheme.appFont(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppTheme.onSurface,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${file.folder}  •  ${_formatDate(file.deletedAt)}  •  ${file.sizeLabel}',
          style: AppTheme.appFont(
            fontSize: 12,
            color: AppTheme.onSurfaceVariant.withAlpha(180),
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Icon(
          Icons.more_vert,
          size: 20,
          color: AppTheme.onSurfaceVariant.withAlpha(120),
        ),
      ),
    );
  }

  // ── Note tile ───────────────────────────────────────────────────────

  Widget _buildNoteTile(VaultNote note) {
    final preview = note.content.length > 80
        ? '${note.content.substring(0, 80)}...'
        : note.content;

    return Dismissible(
      key: ValueKey('note_${note.id}'),
      background: _buildSwipeBackground(
        alignment: Alignment.centerLeft,
        color: const Color(0xFF2E7D32),
        icon: Icons.restore,
      ),
      secondaryBackground: _buildSwipeBackground(
        alignment: Alignment.centerRight,
        color: AppTheme.error,
        icon: Icons.delete_forever,
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          _restoreNote(note);
        } else {
          _permanentlyDeleteNote(note);
        }
        return false;
      },
      child: ListTile(
        onTap: () => _showNoteOptions(note),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppTheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(Icons.note_outlined, color: AppTheme.primary, size: 22),
        ),
        title: Text(
          note.title,
          style: AppTheme.appFont(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppTheme.onSurface,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (preview.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                preview,
                style: AppTheme.appFont(
                  fontSize: 12,
                  color: AppTheme.onSurfaceVariant.withAlpha(140),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 2),
            Text(
              _formatDate(note.deletedAt),
              style: AppTheme.appFont(
                fontSize: 11,
                color: AppTheme.onSurfaceVariant.withAlpha(120),
              ),
            ),
          ],
        ),
        trailing: Icon(
          Icons.more_vert,
          size: 20,
          color: AppTheme.onSurfaceVariant.withAlpha(120),
        ),
      ),
    );
  }

  // ── Swipe background ────────────────────────────────────────────────

  Widget _buildSwipeBackground({
    required Alignment alignment,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      color: color.withAlpha(40),
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Icon(icon, color: color, size: 28),
    );
  }
}
