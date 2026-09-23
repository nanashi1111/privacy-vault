import 'dart:io';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:url_launcher/url_launcher.dart';
import 'package:vault_core/vault_core.dart';

import '../../services/app_config.dart';
import '../../services/desktop_shell.dart';
import '../../services/session.dart';
import '../app.dart';
import '../theme.dart';
import '../widgets.dart';
import 'notes_view.dart';
import 'settings_screen.dart';
import 'viewer_screen.dart';

enum SectionType { folder, photos, videos, documents, favorites, notes, trash }

class Section {
  const Section(this.type, [this.folderId]);
  final SectionType type;
  final String? folderId;
  @override
  bool operator ==(Object o) =>
      o is Section && o.type == type && o.folderId == folderId;
  @override
  int get hashCode => Object.hash(type, folderId);
}

enum SortBy { name, date, size, kind }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Section _section = const Section(SectionType.folder);
  final Set<String> _selected = {};
  String? _anchor;
  String _query = '';
  bool _dragging = false;
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  final _gridFocus = FocusNode();
  final Map<String, Uint8List?> _thumbs = {};
  final Set<String> _expanded = {};
  String? _lastTapId;
  DateTime _lastTapAt = DateTime(0);

  VaultSession get session => AppScope.of(context).session;
  AppConfig get config => AppScope.of(context).config;
  Vault get vault => session.vault;

  // ─────────────────────────────── prefs

  bool get _grid => vault.index.prefs['viewMode'] != 'list';
  SortBy get _sortBy =>
      SortBy.values.asNameMap()[vault.index.prefs['sortBy']] ?? SortBy.date;
  bool get _sortAsc => vault.index.prefs['sortAsc'] as bool? ?? false;

  void _setPref(String k, Object v) {
    vault.index.prefs[k] = v;
    session.changed();
    setState(() {});
  }

  // ─────────────────────────────── data

  List<VaultFolder> get _folders {
    if (_section.type != SectionType.folder || _query.isNotEmpty)
      return const [];
    return vault.childFolders(_section.folderId);
  }

  List<VaultItem> get _items {
    final q = _query.toLowerCase();
    Iterable<VaultItem> src = switch (_section.type) {
      SectionType.folder =>
        q.isEmpty
            ? vault.activeItems.where((i) => i.folderId == _section.folderId)
            : _section.folderId == null
            ? vault.activeItems
            : vault.activeItems.where(
                (i) =>
                    i.folderId != null &&
                    vault
                        .folderSubtree(_section.folderId!)
                        .contains(i.folderId),
              ),
      SectionType.photos => vault.activeItems.where(
        (i) => i.kind == ItemKind.image,
      ),
      SectionType.videos => vault.activeItems.where(
        (i) => i.kind == ItemKind.video,
      ),
      SectionType.documents => vault.activeItems.where(
        (i) => i.kind != ItemKind.image && i.kind != ItemKind.video,
      ),
      SectionType.favorites => vault.activeItems.where((i) => i.favorite),
      SectionType.trash => vault.trashedItems,
      SectionType.notes => const <VaultItem>[],
    };
    if (q.isNotEmpty) src = src.where((i) => i.name.toLowerCase().contains(q));
    final list = src.toList();
    int cmp(VaultItem a, VaultItem b) => switch (_sortBy) {
      SortBy.name => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      SortBy.date => a.addedAt.compareTo(b.addedAt),
      SortBy.size => a.size.compareTo(b.size),
      SortBy.kind =>
        a.kind.index != b.kind.index
            ? a.kind.index.compareTo(b.kind.index)
            : a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    };
    list.sort((a, b) => _sortAsc ? cmp(a, b) : cmp(b, a));
    return list;
  }

  List<VaultItem> get _selectedItems =>
      _selected.map(vault.itemById).whereType<VaultItem>().toList();

  Uint8List? _thumb(VaultItem i) {
    if (!i.hasThumb) return null;
    return _thumbs.putIfAbsent(i.id, () => vault.readThumbnailSync(i));
  }

  void _go(Section s) {
    setState(() {
      _section = s;
      _selected.clear();
      _anchor = null;
      _query = '';
      _search.clear();
    });
  }

  // ─────────────────────────────── selection

  void _tapItem(VaultItem item, List<VaultItem> visible) {
    final now = DateTime.now();
    final isDouble =
        _lastTapId == item.id &&
        now.difference(_lastTapAt) < const Duration(milliseconds: 380);
    _lastTapId = item.id;
    _lastTapAt = now;
    if (isDouble) {
      _open(item, visible);
      return;
    }
    final keys = HardwareKeyboard.instance;
    final toggle = keys.isMetaPressed || keys.isControlPressed;
    setState(() {
      if (keys.isShiftPressed && _anchor != null) {
        final a = visible.indexWhere((i) => i.id == _anchor);
        final b = visible.indexOf(item);
        if (a >= 0 && b >= 0) {
          if (!toggle) _selected.clear();
          for (var k = (a < b ? a : b); k <= (a < b ? b : a); k++) {
            _selected.add(visible[k].id);
          }
          return;
        }
      }
      if (toggle) {
        _selected.contains(item.id)
            ? _selected.remove(item.id)
            : _selected.add(item.id);
      } else {
        _selected
          ..clear()
          ..add(item.id);
      }
      _anchor = item.id;
    });
    _gridFocus.requestFocus();
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    final mod =
        HardwareKeyboard.instance.isMetaPressed ||
        HardwareKeyboard.instance.isControlPressed;
    final items = _items;
    if (mod && k == LogicalKeyboardKey.keyA) {
      setState(() => _selected.addAll(items.map((i) => i.id)));
      return KeyEventResult.handled;
    }
    if (mod && k == LogicalKeyboardKey.keyF) {
      _searchFocus.requestFocus();
      return KeyEventResult.handled;
    }
    if (mod && k == LogicalKeyboardKey.keyO) {
      _importFiles();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.escape) {
      setState(_selected.clear);
      return KeyEventResult.handled;
    }
    if (_selected.isEmpty) return KeyEventResult.ignored;
    if (k == LogicalKeyboardKey.enter) {
      _open(_selectedItems.first, items);
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.delete ||
        (k == LogicalKeyboardKey.backspace && mod)) {
      _section.type == SectionType.trash
          ? _purge(_selectedItems)
          : _trash(_selectedItems);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  // ─────────────────────────────── actions

  void _open(VaultItem item, List<VaultItem> visible) {
    if (_section.type == SectionType.trash) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            ViewerScreen(items: visible, initialIndex: visible.indexOf(item)),
      ),
    );
  }

  Future<void> _openExternally(VaultItem item) async {
    final ok = await confirm(
      context,
      title: 'Open with another app?',
      message:
          'A temporary decrypted copy of “${item.name}” will be created for the other app. '
          'Privacy Vault deletes it when the vault locks, but the other app may keep its own '
          'copies (recent files, caches).',
      ok: 'Open',
    );
    if (!ok || !mounted) return;
    try {
      final path = await session.exportToTemp(item);
      await launchUrl(Uri.file(path));
    } catch (e) {
      if (mounted) toast(context, 'Could not open: $e', error: true);
    }
  }

  String? get _importTarget =>
      _section.type == SectionType.folder ? _section.folderId : null;

  Future<void> _importFiles() async {
    final files = await openFiles(confirmButtonText: 'Import');
    if (files.isEmpty) return;
    await _import(files.map((f) => f.path).toList());
  }

  Future<void> _importFolder() async {
    final dir = await getDirectoryPath(confirmButtonText: 'Import folder');
    if (dir == null) return;
    await _import([dir]);
  }

  Future<void> _import(List<String> paths) async {
    final result = await session.importPaths(paths, folderId: _importTarget);
    if (!mounted) return;
    if (result.failed.isNotEmpty) {
      toast(
        context,
        'Imported ${result.items.length}, failed ${result.failed.length}: ${result.failed.join(', ')}',
        error: true,
      );
    }
    if (result.importedSources.isEmpty) return;
    var delete = config.afterImport == OriginalsAction.delete;
    if (config.afterImport == OriginalsAction.ask) {
      delete = await confirm(
        context,
        title: 'Remove the originals?',
        message:
            '${result.importedSources.length} file(s) are now encrypted in the vault. '
            'Delete the unencrypted originals from disk?\n\n'
            'Files are overwritten before deletion, but on SSDs and modern file systems '
            'old copies may still be recoverable, and backups (Time Machine, OneDrive…) '
            'are not affected.',
        ok: 'Delete originals',
        destructive: true,
      );
    }
    if (!delete) return;
    var failed = 0;
    for (final src in result.importedSources) {
      try {
        overwriteAndDelete(src);
      } catch (_) {
        failed++;
      }
    }
    for (final pth in paths) {
      if (Directory(pth).existsSync()) _removeIfEmpty(Directory(pth));
    }
    if (mounted) {
      toast(
        context,
        failed == 0
            ? 'Originals deleted'
            : '$failed original(s) could not be deleted',
        error: failed > 0,
      );
    }
  }

  /// Deletes a directory tree only if it contains no files besides .DS_Store.
  static void _removeIfEmpty(Directory d) {
    final files = d
        .listSync(recursive: true)
        .whereType<File>()
        .where(
          (f) =>
              p.basename(f.path) != '.DS_Store' &&
              p.basename(f.path) != 'Thumbs.db',
        );
    if (files.isEmpty) {
      try {
        d.deleteSync(recursive: true);
      } catch (_) {}
    }
  }

  Future<void> _export(List<VaultItem> items) async {
    if (items.isEmpty) return;
    final dir = await getDirectoryPath(confirmButtonText: 'Export here');
    if (dir == null) return;
    await session.exportItems(items, dir);
    if (mounted) toast(context, 'Exported ${items.length} item(s) to $dir');
  }

  void _trash(List<VaultItem> items) {
    if (items.isEmpty) return;
    vault.trashItems(items);
    _selected.clear();
    session.changed();
    setState(() {});
    toast(
      context,
      'Moved ${items.length} item(s) to Trash',
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () {
          if (!session.isUnlocked) return;
          vault.restoreItems(items);
          session.changed();
          setState(() {});
        },
      ),
    );
  }

  Future<void> _purge(List<VaultItem> items) async {
    if (items.isEmpty) return;
    final ok = await confirm(
      context,
      title: 'Delete permanently?',
      message:
          '${items.length} item(s) will be erased from the vault. This cannot be undone.',
      ok: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    vault.purgeItems(items);
    _selected.clear();
    session.changed();
    setState(() {});
  }

  void _restore(List<VaultItem> items) {
    vault.restoreItems(items);
    _selected.clear();
    session.changed();
    setState(() {});
  }

  Future<void> _rename(VaultItem item) async {
    final name = await promptText(context, title: 'Rename', initial: item.name);
    if (name == null || name.isEmpty) return;
    vault.renameItem(item, name);
    session.changed();
    setState(() {});
  }

  Future<void> _move(List<VaultItem> items) async {
    final target = await pickFolder(
      context,
      vault,
      title: 'Move ${items.length} item(s) to…',
    );
    if (target == null) return;
    vault.moveItems(items, target.isEmpty ? null : target);
    _selected.clear();
    session.changed();
    setState(() {});
  }

  void _toggleFavorite(List<VaultItem> items) {
    final fav = !items.every((i) => i.favorite);
    for (final i in items) {
      i.favorite = fav;
    }
    session.changed();
    setState(() {});
  }

  Future<void> _newFolder([String? parentId]) async {
    final name = await promptText(
      context,
      title: 'New folder',
      initial: 'New folder',
      ok: 'Create',
    );
    if (name == null || name.isEmpty) return;
    final f = vault.createFolder(name, parentId: parentId ?? _importTarget);
    if (f.parentId != null) _expanded.add(f.parentId!);
    session.changed();
    setState(() {});
  }

  Future<void> _renameFolder(VaultFolder f) async {
    final name = await promptText(
      context,
      title: 'Rename folder',
      initial: f.name,
    );
    if (name == null || name.isEmpty) return;
    f.name = name;
    session.changed();
    setState(() {});
  }

  Future<void> _deleteFolder(VaultFolder f) async {
    final ids = vault.folderSubtree(f.id);
    final count = vault.activeItems
        .where((i) => ids.contains(i.folderId))
        .length;
    final ok = await confirm(
      context,
      title: 'Delete “${f.name}”?',
      message: count == 0
          ? 'The folder and its subfolders will be removed.'
          : 'The folder and its subfolders will be removed; $count item(s) move to Trash.',
      ok: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    vault.deleteFolder(f);
    if (_section.folderId != null && ids.contains(_section.folderId)) {
      _section = Section(SectionType.folder, f.parentId);
    }
    session.changed();
    setState(() {});
  }

  void _dropOnFolder(List<String> ids, String? folderId) {
    final items = ids.map(vault.itemById).whereType<VaultItem>().toList();
    vault.moveItems(items, folderId);
    _selected.clear();
    session.changed();
    setState(() {});
    toast(
      context,
      'Moved ${items.length} item(s) to ${vault.folderById(folderId)?.name ?? 'All files'}',
    );
  }

  Future<void> _itemMenu(
    VaultItem item,
    Offset pos,
    List<VaultItem> visible,
  ) async {
    if (!_selected.contains(item.id)) {
      setState(() {
        _selected
          ..clear()
          ..add(item.id);
        _anchor = item.id;
      });
    }
    final sel = _selectedItems;
    final single = sel.length == 1;
    final inTrash = _section.type == SectionType.trash;
    final action = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(pos.dx, pos.dy, pos.dx, pos.dy),
      items: inTrash
          ? const [
              PopupMenuItem(
                value: 'restore',
                child: _MenuRow(Icons.restore, 'Restore'),
              ),
              PopupMenuItem(
                value: 'purge',
                child: _MenuRow(
                  Icons.delete_forever_outlined,
                  'Delete permanently',
                ),
              ),
            ]
          : [
              if (single)
                const PopupMenuItem(
                  value: 'open',
                  child: _MenuRow(Icons.open_in_full, 'Open'),
                ),
              if (single)
                const PopupMenuItem(
                  value: 'external',
                  child: _MenuRow(Icons.open_in_new, 'Open with default app…'),
                ),
              const PopupMenuItem(
                value: 'export',
                child: _MenuRow(Icons.file_download_outlined, 'Export…'),
              ),
              const PopupMenuDivider(),
              if (single)
                const PopupMenuItem(
                  value: 'rename',
                  child: _MenuRow(Icons.edit_outlined, 'Rename'),
                ),
              const PopupMenuItem(
                value: 'move',
                child: _MenuRow(Icons.drive_file_move_outline, 'Move to…'),
              ),
              PopupMenuItem(
                value: 'fav',
                child: _MenuRow(
                  sel.every((i) => i.favorite)
                      ? Icons.star
                      : Icons.star_outline,
                  sel.every((i) => i.favorite)
                      ? 'Remove from Favorites'
                      : 'Add to Favorites',
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'trash',
                child: _MenuRow(Icons.delete_outline, 'Move to Trash'),
              ),
            ],
    );
    switch (action) {
      case 'open':
        _open(item, visible);
      case 'external':
        _openExternally(item);
      case 'export':
        _export(sel);
      case 'rename':
        _rename(item);
      case 'move':
        _move(sel);
      case 'fav':
        _toggleFavorite(sel);
      case 'trash':
        _trash(sel);
      case 'restore':
        _restore(sel);
      case 'purge':
        _purge(sel);
    }
  }

  Future<void> _folderMenu(VaultFolder f, Offset pos) async {
    final action = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(pos.dx, pos.dy, pos.dx, pos.dy),
      items: const [
        PopupMenuItem(
          value: 'open',
          child: _MenuRow(Icons.folder_open_outlined, 'Open'),
        ),
        PopupMenuItem(
          value: 'sub',
          child: _MenuRow(Icons.create_new_folder_outlined, 'New subfolder'),
        ),
        PopupMenuItem(
          value: 'rename',
          child: _MenuRow(Icons.edit_outlined, 'Rename'),
        ),
        PopupMenuDivider(),
        PopupMenuItem(
          value: 'delete',
          child: _MenuRow(Icons.delete_outline, 'Delete folder'),
        ),
      ],
    );
    switch (action) {
      case 'open':
        _go(Section(SectionType.folder, f.id));
      case 'sub':
        _newFolder(f.id);
      case 'rename':
        _renameFolder(f);
      case 'delete':
        _deleteFolder(f);
    }
  }

  // ─────────────────────────────── build

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: session.revision,
      builder: (context, _, _) {
        if (!session.isUnlocked) return const SizedBox();
        // While the window animates between the calculator size (380 px) and
        // the normal size (lock/unlock in calculator mode), skip the layout
        // instead of overflowing for a frame or two.
        if (MediaQuery.sizeOf(context).width < 760) {
          return ColoredBox(color: Theme.of(context).colorScheme.surface);
        }
        void openSettings() => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.comma, meta: true):
                openSettings,
            const SingleActivator(LogicalKeyboardKey.comma, control: true):
                openSettings,
          },
          child: Scaffold(
            body: Stack(
              children: [
                Row(
                  children: [
                    SizedBox(width: 248, child: _sidebar()),
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: _section.type == SectionType.notes
                          ? const NotesView()
                          : Column(
                              children: [
                                _toolbar(),
                                const Divider(height: 1),
                                Expanded(child: _content()),
                                _statusBar(),
                              ],
                            ),
                    ),
                  ],
                ),
                Positioned(
                  right: 16,
                  bottom: 40,
                  child: _TaskPanel(session: session),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sidebar() {
    final s = Theme.of(context).colorScheme;
    final active = vault.activeItems;
    int count(bool Function(VaultItem) f) => active.where(f).length;
    final label =
        config.vaults
            .where((v) => v.path == vault.path)
            .map((v) => v.label)
            .firstOrNull ??
        p.basename(vault.path);
    return Material(
      color: s.surfaceContainer,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 12, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(child: BrandTitle()),
                IconButton(
                  tooltip: 'Lock (${DesktopShell.hotkeyLabel})',
                  icon: Icon(Icons.lock_outline, color: s.primary),
                  onPressed: () => session.lock(LockReason.manual),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
            child: Row(
              children: [
                Icon(
                  Icons.inventory_2_outlined,
                  size: 14,
                  color: s.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: s.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: s.outlineVariant),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _navTile(
                  Icons.folder_copy_outlined,
                  'All files',
                  const Section(SectionType.folder),
                  count: active.length,
                  dropFolder: true,
                ),
                _navTile(
                  Icons.image_outlined,
                  'Photos',
                  const Section(SectionType.photos),
                  count: count((i) => i.kind == ItemKind.image),
                ),
                _navTile(
                  Icons.movie_outlined,
                  'Videos',
                  const Section(SectionType.videos),
                  count: count((i) => i.kind == ItemKind.video),
                ),
                _navTile(
                  Icons.description_outlined,
                  'Documents',
                  const Section(SectionType.documents),
                  count: count(
                    (i) => i.kind != ItemKind.image && i.kind != ItemKind.video,
                  ),
                ),
                _navTile(
                  Icons.star_outline,
                  'Favorites',
                  const Section(SectionType.favorites),
                  count: count((i) => i.favorite),
                ),
                _navTile(
                  Icons.sticky_note_2_outlined,
                  'Notes',
                  const Section(SectionType.notes),
                  count: vault.index.notes.where((n) => !n.isDeleted).length,
                ),
                _navTile(
                  Icons.delete_outline,
                  'Trash',
                  const Section(SectionType.trash),
                  count: vault.trashedItems.length,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 18, 0, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'FOLDERS',
                          style: TextStyle(
                            fontSize: 11,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w700,
                            color: s.onSurfaceVariant,
                          ),
                        ),
                      ),
                      IconButton(
                        iconSize: 18,
                        tooltip: 'New folder',
                        icon: const Icon(Icons.add),
                        onPressed: () => _newFolder(null),
                      ),
                    ],
                  ),
                ),
                ..._folderTree(null, 0),
              ],
            ),
          ),
          const Divider(height: 1),
          ListTile(
            dense: true,
            leading: const Icon(Icons.settings_outlined),
            title: const Text('Settings'),
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
    );
  }

  List<Widget> _folderTree(String? parentId, int depth) {
    final out = <Widget>[];
    for (final f in vault.childFolders(parentId)) {
      final hasChildren = vault.childFolders(f.id).isNotEmpty;
      final open = _expanded.contains(f.id);
      out.add(
        _navTile(
          open ? Icons.folder_open_outlined : Icons.folder_outlined,
          f.name,
          Section(SectionType.folder, f.id),
          indent: depth * 14.0,
          dropFolder: true,
          folder: f,
          trailing: hasChildren
              ? InkWell(
                  onTap: () => setState(
                    () => open ? _expanded.remove(f.id) : _expanded.add(f.id),
                  ),
                  child: Icon(
                    open ? Icons.expand_more : Icons.chevron_right,
                    size: 18,
                  ),
                )
              : null,
        ),
      );
      if (open) out.addAll(_folderTree(f.id, depth + 1));
    }
    return out;
  }

  Widget _navTile(
    IconData icon,
    String label,
    Section section, {
    int? count,
    double indent = 0,
    bool dropFolder = false,
    VaultFolder? folder,
    Widget? trailing,
  }) {
    final s = Theme.of(context).colorScheme;
    final selected = _section == section;
    Widget tile(bool hovering) => Material(
      color: hovering
          ? s.primary.withAlpha(51)
          : selected
          ? s.primary.withAlpha(26)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        splashColor: s.primary.withAlpha(30),
        highlightColor: s.primary.withAlpha(15),
        onTap: () => _go(section),
        onSecondaryTapDown: folder == null
            ? null
            : (d) => _folderMenu(folder, d.globalPosition),
        child: Padding(
          padding: EdgeInsets.fromLTRB(16 + indent, 11, 12, 11),
          child: Row(
            children: [
              Icon(
                icon,
                size: 22,
                color: selected ? s.primary : s.onSurfaceVariant,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                    color: selected ? s.primary : s.onSurface,
                  ),
                ),
              ),
              if (count != null && count > 0)
                Text(
                  '$count',
                  style: TextStyle(fontSize: 12, color: s.onSurfaceVariant),
                ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
    if (!dropFolder)
      return Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: tile(false),
      );
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: DragTarget<List<String>>(
        onAcceptWithDetails: (d) => _dropOnFolder(d.data, section.folderId),
        builder: (context, cand, _) => tile(cand.isNotEmpty),
      ),
    );
  }

  String get _title => switch (_section.type) {
    SectionType.folder =>
      vault.folderById(_section.folderId)?.name ?? 'All files',
    SectionType.photos => 'Photos',
    SectionType.videos => 'Videos',
    SectionType.documents => 'Documents',
    SectionType.favorites => 'Favorites',
    SectionType.notes => 'Notes',
    SectionType.trash => 'Trash',
  };

  List<VaultFolder> get _breadcrumbs {
    final out = <VaultFolder>[];
    var f = vault.folderById(_section.folderId);
    while (f != null) {
      out.insert(0, f);
      f = vault.folderById(f.parentId);
    }
    return out;
  }

  Widget _toolbar() {
    final t = Theme.of(context).textTheme;
    final isTrash = _section.type == SectionType.trash;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
      child: Row(
        children: [
          Expanded(
            child:
                _section.type == SectionType.folder && _section.folderId != null
                ? Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      TextButton(
                        onPressed: () => _go(const Section(SectionType.folder)),
                        child: const Text('All files'),
                      ),
                      for (final f in _breadcrumbs) ...[
                        const Icon(Icons.chevron_right, size: 18),
                        TextButton(
                          onPressed: () =>
                              _go(Section(SectionType.folder, f.id)),
                          child: Text(
                            f.name,
                            style: f.id == _section.folderId
                                ? t.titleMedium
                                : null,
                          ),
                        ),
                      ],
                    ],
                  )
                : Text(_title, style: t.titleLarge),
          ),
          SizedBox(
            width: 240,
            child: TextField(
              controller: _search,
              focusNode: _searchFocus,
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: InputDecoration(
                hintText: 'Search',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => setState(() {
                          _search.clear();
                          _query = '';
                        }),
                      ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          PopupMenuButton<Object>(
            tooltip: 'Sort',
            icon: const Icon(Icons.sort),
            onSelected: (v) {
              if (v is SortBy) _setPref('sortBy', v.name);
              if (v == 'asc') _setPref('sortAsc', !_sortAsc);
            },
            itemBuilder: (_) => [
              for (final s in SortBy.values)
                CheckedPopupMenuItem(
                  value: s,
                  checked: _sortBy == s,
                  child: Text('By ${s.name}'),
                ),
              const PopupMenuDivider(),
              CheckedPopupMenuItem(
                value: 'asc',
                checked: _sortAsc,
                child: const Text('Ascending'),
              ),
            ],
          ),
          IconButton(
            tooltip: _grid ? 'List view' : 'Grid view',
            icon: Icon(
              _grid ? Icons.view_list_outlined : Icons.grid_view_outlined,
            ),
            onPressed: () => _setPref('viewMode', _grid ? 'list' : 'grid'),
          ),
          const SizedBox(width: 8),
          if (isTrash)
            FilledButton.tonalIcon(
              onPressed: vault.trashedItems.isEmpty
                  ? null
                  : () async {
                      final ok = await confirm(
                        context,
                        title: 'Empty Trash?',
                        message:
                            'All ${vault.trashedItems.length} item(s) in Trash will be erased permanently.',
                        ok: 'Empty Trash',
                        destructive: true,
                      );
                      if (!ok) return;
                      vault.emptyTrash();
                      session.changed();
                      setState(() {});
                    },
              icon: const Icon(Icons.delete_sweep_outlined),
              label: const Text('Empty Trash'),
            )
          else ...[
            if (_section.type == SectionType.folder)
              IconButton(
                tooltip: 'New folder',
                icon: const Icon(Icons.create_new_folder_outlined),
                onPressed: () => _newFolder(),
              ),
            MenuAnchor(
              builder: (context, ctl, _) => FilledButton.icon(
                onPressed: () => ctl.isOpen ? ctl.close() : ctl.open(),
                icon: const Icon(Icons.add),
                label: const Text('Import'),
              ),
              menuChildren: [
                MenuItemButton(
                  leadingIcon: const Icon(Icons.upload_file_outlined),
                  onPressed: _importFiles,
                  child: const Text('Files…'),
                ),
                MenuItemButton(
                  leadingIcon: const Icon(Icons.drive_folder_upload_outlined),
                  onPressed: _importFolder,
                  child: const Text('Folder…'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _content() {
    final folders = _folders;
    final items = _items;
    final empty = folders.isEmpty && items.isEmpty;
    final body = empty
        ? _emptyState()
        : Focus(
            focusNode: _gridFocus,
            autofocus: true,
            onKeyEvent: _onKey,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => setState(_selected.clear),
              child: _grid
                  ? _gridView(folders, items)
                  : _listView(folders, items),
            ),
          );
    if (_section.type == SectionType.trash) return body;
    return DropTarget(
      onDragEntered: (_) => setState(() => _dragging = true),
      onDragExited: (_) => setState(() => _dragging = false),
      onDragDone: (d) {
        setState(() => _dragging = false);
        _import(d.files.map((f) => f.path).where((s) => s.isNotEmpty).toList());
      },
      child: Stack(
        children: [
          Positioned.fill(child: body),
          if (_dragging)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  margin: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.primaryContainer.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.primary,
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.lock_outline, size: 48),
                        const SizedBox(height: 8),
                        Text(
                          'Drop to encrypt into “$_title”',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    final t = Theme.of(context).textTheme;
    final (icon, title, sub) = switch (_section.type) {
      SectionType.trash => (
        Icons.delete_outline,
        'Trash is empty',
        'Deleted items stay here for ${config.trashRetentionDays} days.',
      ),
      _ when _query.isNotEmpty => (
        Icons.search_off,
        'No matches',
        'Nothing named “$_query” here.',
      ),
      SectionType.favorites => (
        Icons.star_outline,
        'No favorites yet',
        'Right-click an item → Add to Favorites.',
      ),
      _ => (
        Icons.cloud_upload_outlined,
        'Drop files or folders here',
        'They are encrypted on this computer. You can also use Import (⌘/Ctrl+O).',
      ),
    };
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 12),
          Text(title, style: t.titleMedium),
          const SizedBox(height: 4),
          Text(sub, style: t.bodySmall),
        ],
      ),
    );
  }

  Widget _gridView(List<VaultFolder> folders, List<VaultItem> items) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 176,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.84,
      ),
      itemCount: folders.length + items.length,
      itemBuilder: (context, i) {
        if (i < folders.length) return _folderTile(folders[i]);
        final item = items[i - folders.length];
        return _draggable(
          item,
          _ItemTile(
            item: item,
            thumb: _thumb(item),
            selected: _selected.contains(item.id),
            onTap: () => _tapItem(item, items),
            onSecondary: (pos) => _itemMenu(item, pos, items),
          ),
        );
      },
    );
  }

  Widget _listView(List<VaultFolder> folders, List<VaultItem> items) {
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      itemCount: folders.length + items.length,
      itemBuilder: (context, i) {
        if (i < folders.length) {
          final f = folders[i];
          return DragTarget<List<String>>(
            onAcceptWithDetails: (d) => _dropOnFolder(d.data, f.id),
            builder: (context, cand, _) {
              final ids = vault.folderSubtree(f.id);
              final n = vault.activeItems
                  .where((i) => ids.contains(i.folderId))
                  .length;
              return Material(
                color: cand.isNotEmpty
                    ? s.primary.withAlpha(26)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _go(Section(SectionType.folder, f.id)),
                  onSecondaryTapDown: (d) => _folderMenu(f, d.globalPosition),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: s.primaryContainer.withAlpha(30),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.folder,
                            color: s.primaryContainer,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                f.name,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$n file${n == 1 ? '' : 's'}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: s.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          color: s.onSurfaceVariant,
                          size: 22,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        }
        final item = items[i - folders.length];
        final sel = _selected.contains(item.id);
        return _draggable(
          item,
          GestureDetector(
            onSecondaryTapDown: (d) => _itemMenu(item, d.globalPosition, items),
            child: Material(
              color: sel ? s.primary.withAlpha(26) : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _tapItem(item, items),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: colorForKind(item.kind, s).withAlpha(30),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _thumb(item) != null
                            ? Image.memory(
                                _thumb(item)!,
                                fit: BoxFit.cover,
                                gaplessPlayback: true,
                              )
                            : Icon(
                                iconForKind(item.kind),
                                color: colorForKind(item.kind, s),
                                size: 24,
                              ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        flex: 5,
                        child: Text(
                          item.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (item.favorite)
                        const Icon(Icons.star, size: 16, color: Colors.amber),
                      Expanded(
                        flex: 2,
                        child: Text(
                          formatBytes(item.size),
                          style: t.bodySmall,
                          textAlign: TextAlign.right,
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          formatDate(item.deletedAt ?? item.addedAt),
                          style: t.bodySmall,
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _draggable(VaultItem item, Widget child) {
    if (_section.type == SectionType.trash) return child;
    final ids = _selected.contains(item.id) ? _selected.toList() : [item.id];
    return Draggable<List<String>>(
      data: ids,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(ids.length == 1 ? item.name : '${ids.length} items'),
        ),
      ),
      child: child,
    );
  }

  Widget _folderTile(VaultFolder f) {
    final s = Theme.of(context).colorScheme;
    final ids = vault.folderSubtree(f.id);
    final n = vault.activeItems.where((i) => ids.contains(i.folderId)).length;
    return DragTarget<List<String>>(
      onAcceptWithDetails: (d) => _dropOnFolder(d.data, f.id),
      builder: (context, cand, _) => GestureDetector(
        onSecondaryTapDown: (d) => _folderMenu(f, d.globalPosition),
        onTap: () => _go(Section(SectionType.folder, f.id)),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Container(
                    color: cand.isNotEmpty ? s.primary : s.primaryContainer,
                    child: const Center(
                      child: Icon(Icons.folder, size: 56, color: Colors.white),
                    ),
                  ),
                ),
                Container(
                  color: s.surfaceContainer,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Text(
                    '${f.name} ($n)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: s.onSurface,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statusBar() {
    final items = _items;
    final total = items.fold<int>(0, (s, i) => s + i.size);
    final sel = _selectedItems;
    final t = Theme.of(context).textTheme.bodySmall;
    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Row(
        children: [
          Text(
            '${items.length} item${items.length == 1 ? '' : 's'} · ${formatBytes(total)}',
            style: t,
          ),
          if (sel.isNotEmpty) ...[
            const SizedBox(width: 16),
            Text(
              '${sel.length} selected · ${formatBytes(sel.fold(0, (s, i) => s + i.size))}',
              style: t,
            ),
          ],
          const Spacer(),
          Icon(
            Icons.lock,
            size: 12,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 4),
          Text('Encrypted · ChaCha20-Poly1305 · Argon2id', style: t),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow(this.icon, this.label);
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    children: [Icon(icon, size: 18), const SizedBox(width: 12), Text(label)],
  );
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({
    required this.item,
    required this.thumb,
    required this.selected,
    required this.onTap,
    required this.onSecondary,
  });

  final VaultItem item;
  final Uint8List? thumb;
  final bool selected;
  final VoidCallback onTap;
  final void Function(Offset) onSecondary;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final kindColor = item.kind == ItemKind.image
        ? s.primaryContainer
        : item.kind == ItemKind.video
        ? videosColor
        : item.kind == ItemKind.pdf ||
              item.kind == ItemKind.document ||
              item.kind == ItemKind.text
        ? filesColor
        : colorForKind(item.kind, s);
    return GestureDetector(
      onSecondaryTapDown: (d) => onSecondary(d.globalPosition),
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? s.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (thumb != null)
                        Image.memory(
                          thumb!,
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                        )
                      else
                        Container(
                          color: kindColor,
                          child: Icon(
                            iconForKind(item.kind),
                            size: 52,
                            color: Colors.white,
                          ),
                        ),
                      if (item.kind == ItemKind.video && thumb != null)
                        const Center(
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: Colors.black54,
                            child: Icon(Icons.play_arrow, color: Colors.white),
                          ),
                        ),
                      if (item.favorite)
                        const Positioned(
                          top: 6,
                          right: 6,
                          child: Icon(
                            Icons.star,
                            color: Colors.amber,
                            size: 20,
                          ),
                        ),
                      if (selected)
                        Positioned(
                          top: 6,
                          left: 6,
                          child: CircleAvatar(
                            radius: 11,
                            backgroundColor: s.primary,
                            child: Icon(
                              Icons.check,
                              size: 14,
                              color: s.onPrimary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  color: selected
                      ? s.primary.withAlpha(38)
                      : s.surfaceContainer,
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: s.onSurface,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        formatBytes(item.size),
                        style: TextStyle(
                          fontSize: 12,
                          color: s.onSurfaceVariant,
                        ),
                      ),
                    ],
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

class _TaskPanel extends StatelessWidget {
  const _TaskPanel({required this.session});
  final VaultSession session;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: session.tasks,
      builder: (context, tasks, _) {
        if (tasks.isEmpty) return const SizedBox();
        return SizedBox(
          width: 340,
          child: Card(
            elevation: 6,
            color: Theme.of(context).colorScheme.surfaceContainerHigh,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final t in tasks)
                    ListenableBuilder(
                      listenable: t,
                      builder: (context, _) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  t.done
                                      ? (t.error == null
                                            ? Icons.check_circle
                                            : Icons.error_outline)
                                      : Icons.lock_clock_outlined,
                                  size: 18,
                                  color: t.error != null
                                      ? Theme.of(context).colorScheme.error
                                      : null,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    t.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  iconSize: 16,
                                  visualDensity: VisualDensity.compact,
                                  tooltip: t.done
                                      ? 'Dismiss'
                                      : 'Cancel after current file',
                                  icon: const Icon(Icons.close),
                                  onPressed: () {
                                    if (t.done) {
                                      session.dismissTask(t);
                                    } else {
                                      t.cancelled = true;
                                    }
                                  },
                                ),
                              ],
                            ),
                            if (t.detail.isNotEmpty || t.error != null)
                              Text(
                                t.error ?? t.detail,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            if (!t.done) ...[
                              const SizedBox(height: 6),
                              LinearProgressIndicator(value: t.progress),
                            ],
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Folder picker. Returns '' for the root, a folder id, or null if cancelled.
Future<String?> pickFolder(
  BuildContext context,
  Vault vault, {
  required String title,
}) {
  String? chosen = '';
  return showDialog<String>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setState) {
        List<Widget> tree(String? parent, int depth) => [
          for (final f in vault.childFolders(parent)) ...[
            ListTile(
              dense: true,
              selected: chosen == f.id,
              contentPadding: EdgeInsets.only(left: 16.0 + depth * 18),
              leading: const Icon(Icons.folder_outlined),
              title: Text(f.name),
              onTap: () => setState(() => chosen = f.id),
            ),
            ...tree(f.id, depth + 1),
          ],
        ];
        return AlertDialog(
          title: Text(title),
          content: SizedBox(
            width: 380,
            height: 360,
            child: ListView(
              children: [
                ListTile(
                  dense: true,
                  selected: chosen == '',
                  leading: const Icon(Icons.folder_copy_outlined),
                  title: const Text('All files (top level)'),
                  onTap: () => setState(() => chosen = ''),
                ),
                ...tree(null, 1),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, chosen),
              child: const Text('Move here'),
            ),
          ],
        );
      },
    ),
  );
}
