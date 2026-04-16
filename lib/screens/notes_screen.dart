import 'package:flutter/material.dart';

import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/services/analytics_service.dart';
import 'package:calculator_vault/services/file_service.dart';
import 'package:calculator_vault/theme/app_theme.dart';
import 'package:calculator_vault/widgets/app_scaffold.dart';
import 'package:calculator_vault/screens/note_editor_screen.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  List<VaultNote> _notes = [];
  List<VaultNote> _filteredNotes = [];
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    AnalyticsService.instance.logScreenView('notes');
    _loadNotes();
    FileService.dataVersion.addListener(_onDataChanged);
  }

  @override
  void dispose() {
    FileService.dataVersion.removeListener(_onDataChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) _loadNotes();
  }

  void _loadNotes() {
    setState(() {
      _notes = FileService.getNotes();
      _applyFilter();
    });
  }

  void _applyFilter() {
    final query = _searchController.text.toLowerCase().trim();
    if (query.isEmpty) {
      _filteredNotes = List.of(_notes);
    } else {
      _filteredNotes = _notes.where((note) {
        return note.title.toLowerCase().contains(query) ||
            note.content.toLowerCase().contains(query);
      }).toList();
    }
  }

  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if (!_isSearching) {
        _searchController.clear();
        _applyFilter();
      }
    });
  }

  void _openEditor({VaultNote? note}) {
    Navigator.of(context)
        .push(
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(note: note),
      ),
    )
        .then((_) {
      _loadNotes();
    });
  }

  void _showNoteOptions(VaultNote note) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return Material(
          color: AppTheme.surfaceContainerHigh,
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.onSurfaceVariant.withAlpha(80),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                ListTile(
                  leading: Icon(Icons.edit_outlined, color: AppTheme.primary),
                  title: Text(
                    AppLocalizations.of(ctx).edit,
                    style: AppTheme.appFont(color: AppTheme.onSurface),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _openEditor(note: note);
                  },
                ),
                ListTile(
                  leading: Icon(Icons.delete_outline, color: AppTheme.error),
                  title: Text(
                    AppLocalizations.of(ctx).delete,
                    style: AppTheme.appFont(color: AppTheme.error),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _deleteNote(note);
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  void _deleteNote(VaultNote note) {
    FileService.deleteNote(note.id);
    _loadNotes();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context).movedToRecycleBin,
          style: AppTheme.appFont(color: AppTheme.onSurface),
        ),
        backgroundColor: AppTheme.surfaceContainerHigh,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        action: SnackBarAction(
          label: AppLocalizations.of(context).undo,
          textColor: AppTheme.primary,
          onPressed: () {
            // Re-create the note to undo deletion
            FileService.createNote(note.title, note.content).then((_) {
              _loadNotes();
            });
          },
        ),
      ),
    );
  }

  String _timeAgo(DateTime dateTime, AppLocalizations l) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inSeconds < 60) return l.justNow;
    if (diff.inMinutes < 60) return l.minutesAgo(diff.inMinutes);
    if (diff.inHours < 24) return l.hoursAgo(diff.inHours);
    if (diff.inDays < 30) return l.daysAgo(diff.inDays);
    if (diff.inDays < 365) return l.monthsAgo((diff.inDays / 30).floor());
    return l.yearsAgo((diff.inDays / 365).floor());
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final l = AppLocalizations.of(context);
    return AppScaffold(
      title: l.notes,
      actions: [
        IconButton(
          icon: Icon(
            _isSearching ? Icons.close : Icons.search,
            color: AppTheme.primary,
          ),
          onPressed: _toggleSearch,
        ),
      ],
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.primary,
        onPressed: () => _openEditor(),
        child: Icon(Icons.add, color: AppTheme.surface),
      ),
      body: Column(
        children: [
          // Search bar
          if (_isSearching)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                style: AppTheme.appFont(
                  color: AppTheme.onSurface,
                  fontSize: 14,
                ),
                decoration: InputDecoration(
                  hintText: l.searchNotes,
                  hintStyle: AppTheme.appFont(
                    color: AppTheme.onSurfaceVariant,
                    fontSize: 14,
                  ),
                  prefixIcon: Icon(
                    Icons.search,
                    color: AppTheme.onSurfaceVariant,
                    size: 20,
                  ),
                  filled: true,
                  fillColor: AppTheme.surfaceContainerHigh,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                onChanged: (_) {
                  setState(() {
                    _applyFilter();
                  });
                },
              ),
            ),

          // Content
          Expanded(
            child: _filteredNotes.isEmpty
                ? _buildEmptyState()
                : _buildMasonryGrid(),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final l = AppLocalizations.of(context);
    final isFiltering = _searchController.text.isNotEmpty;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isFiltering ? Icons.search_off : Icons.note_alt_outlined,
              size: 64,
              color: AppTheme.onSurfaceVariant.withAlpha(100),
            ),
            const SizedBox(height: 16),
            Text(
              isFiltering ? l.noMatchingNotes : l.noNotesYet,
              style: AppTheme.appFont(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppTheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isFiltering
                  ? l.tryDifferentSearch
                  : l.tapToCreateNote,
              style: AppTheme.appFont(
                fontSize: 14,
                color: AppTheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMasonryGrid() {
    // Split notes into two columns for masonry layout
    final leftColumn = <VaultNote>[];
    final rightColumn = <VaultNote>[];

    for (int i = 0; i < _filteredNotes.length; i++) {
      if (i.isEven) {
        leftColumn.add(_filteredNotes[i]);
      } else {
        rightColumn.add(_filteredNotes[i]);
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              children: [
                for (int i = 0; i < leftColumn.length; i++)
                  _buildNoteCard(leftColumn[i], i, isLeftColumn: true),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              children: [
                for (int i = 0; i < rightColumn.length; i++)
                  _buildNoteCard(rightColumn[i], i, isLeftColumn: false),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoteCard(VaultNote note, int indexInColumn,
      {required bool isLeftColumn}) {
    // Alternate colors: even indices in each column get dark, odd get light
    final globalIndex =
        isLeftColumn ? indexInColumn * 2 : indexInColumn * 2 + 1;
    final isDark = globalIndex % 3 != 1; // Alternate pattern for variety
    final bgColor = isDark
        ? AppTheme.surfaceContainerHigh
        : AppTheme.onSurface;
    final titleColor =
        isDark ? AppTheme.onSurface : AppTheme.surface;
    final contentColor =
        isDark ? AppTheme.onSurfaceVariant : AppTheme.surfaceContainerHigh;
    final timeColor =
        isDark ? AppTheme.onSurfaceVariant.withAlpha(150) : AppTheme.surfaceContainerHighest;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: () => _openEditor(note: note),
        onLongPress: () => _showNoteOptions(note),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (note.title.isNotEmpty)
                  Text(
                    note.title,
                    style: AppTheme.appFont(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: titleColor,
                    ),
                  ),
                if (note.title.isNotEmpty && note.content.isNotEmpty)
                  const SizedBox(height: 8),
                if (note.content.isNotEmpty)
                  Text(
                    note.content,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.appFont(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: contentColor,
                      height: 1.5,
                    ),
                  ),
                const SizedBox(height: 12),
                Text(
                  _timeAgo(note.updatedAt, AppLocalizations.of(context)),
                  style: AppTheme.appFont(
                    fontSize: 11,
                    color: timeColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
