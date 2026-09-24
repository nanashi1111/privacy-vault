import 'package:flutter/material.dart';
import 'package:vault_core/vault_core.dart';

import '../../services/platform_services.dart';
import '../app.dart';
import '../widgets.dart';

/// Two-pane encrypted notes: list (search, pinned first) + editor. Edits are
/// saved through the session's debounced index write.
class NotesView extends StatefulWidget {
  const NotesView({super.key});

  @override
  State<NotesView> createState() => _NotesViewState();
}

class _NotesViewState extends State<NotesView> {
  String? _selectedId;
  String _query = '';
  bool _showTrash = false;
  final _title = TextEditingController();
  final _body = TextEditingController();
  String? _boundId;

  Vault get vault => AppScope.of(context).session.vault;

  List<VaultNote> get _notes {
    final q = _query.toLowerCase();
    final list = vault.index.notes
        .where((n) => n.isDeleted == _showTrash)
        .where((n) => q.isEmpty || n.title.toLowerCase().contains(q) || n.content.toLowerCase().contains(q))
        .toList()
      ..sort((a, b) {
        if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });
    return list;
  }

  VaultNote? get _current {
    for (final n in vault.index.notes) {
      if (n.id == _selectedId) return n;
    }
    return null;
  }

  void _bind(VaultNote? n) {
    if (n?.id == _boundId) return;
    _boundId = n?.id;
    _title.text = n?.title ?? '';
    _body.text = n?.content ?? '';
  }

  void _edit() {
    final n = _current;
    if (n == null) return;
    vault.updateNote(n, title: _title.text, content: _body.text);
    AppScope.of(context).session.changed();
  }

  void _new() {
    final n = vault.createNote();
    AppScope.of(context).session.changed();
    setState(() {
      _showTrash = false;
      _selectedId = n.id;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final scope = AppScope.of(context);
    final notes = _notes;
    final cur = _current;
    _bind(cur);
    return Row(children: [
      SizedBox(
        width: 300,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
            child: Row(children: [
              Expanded(child: Text(_showTrash ? 'Deleted notes' : 'Notes', style: t.titleLarge)),
              IconButton(
                tooltip: _showTrash ? 'Back to notes' : 'Deleted notes',
                icon: Icon(_showTrash ? Icons.arrow_back : Icons.delete_outline),
                onPressed: () => setState(() {
                  _showTrash = !_showTrash;
                  _selectedId = null;
                }),
              ),
              IconButton.filledTonal(tooltip: 'New note', icon: const Icon(Icons.add), onPressed: _new),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: const InputDecoration(hintText: 'Search notes', prefixIcon: Icon(Icons.search, size: 20)),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: notes.isEmpty
                ? Center(child: Text(_showTrash ? 'No deleted notes' : 'No notes yet', style: t.bodySmall))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    itemCount: notes.length,
                    itemBuilder: (_, i) {
                      final n = notes[i];
                      final title = n.title.trim().isEmpty ? 'Untitled' : n.title;
                      final preview = n.content.replaceAll('\n', ' ').trim();
                      return Card(
                        color: n.id == _selectedId ? s.secondaryContainer : s.surfaceContainerLow,
                        margin: const EdgeInsets.only(bottom: 6),
                        child: ListTile(
                          onTap: () => setState(() => _selectedId = n.id),
                          title: Row(children: [
                            if (n.pinned) const Padding(
                              padding: EdgeInsets.only(right: 4),
                              child: Icon(Icons.push_pin, size: 14),
                            ),
                            Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis)),
                          ]),
                          subtitle: Text(
                            preview.isEmpty ? formatDate(n.updatedAt) : preview,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ]),
      ),
      const VerticalDivider(width: 1),
      Expanded(
        child: cur == null
            ? Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.sticky_note_2_outlined, size: 56, color: s.outline),
                  const SizedBox(height: 8),
                  Text('Select a note or create a new one', style: t.bodyMedium),
                ]),
              )
            : Padding(
                padding: const EdgeInsets.fromLTRB(28, 16, 20, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Text('Edited ${formatDate(cur.updatedAt)}', style: t.bodySmall),
                    const Spacer(),
                    if (cur.isDeleted) ...[
                      TextButton.icon(
                        icon: const Icon(Icons.restore),
                        label: const Text('Restore'),
                        onPressed: () {
                          vault.restoreNote(cur);
                          scope.session.changed();
                          setState(() => _selectedId = null);
                        },
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.delete_forever_outlined),
                        label: const Text('Delete forever'),
                        onPressed: () async {
                          final ok = await confirm(context,
                              title: 'Delete note forever?', message: 'This cannot be undone.',
                              ok: 'Delete', destructive: true);
                          if (!ok) return;
                          vault.purgeNote(cur);
                          scope.session.changed();
                          setState(() => _selectedId = null);
                        },
                      ),
                    ] else ...[
                      IconButton(
                        tooltip: cur.pinned ? 'Unpin' : 'Pin',
                        icon: Icon(cur.pinned ? Icons.push_pin : Icons.push_pin_outlined),
                        onPressed: () {
                          vault.updateNote(cur, pinned: !cur.pinned);
                          scope.session.changed();
                          setState(() {});
                        },
                      ),
                      IconButton(
                        tooltip: 'Copy text (clipboard clears in ${scope.config.clipboardClearSeconds}s)',
                        icon: const Icon(Icons.copy_outlined),
                        onPressed: () {
                          ClipboardGuard.copy(cur.content, clearAfterSeconds: scope.config.clipboardClearSeconds);
                          toast(context, 'Copied — clipboard clears in ${scope.config.clipboardClearSeconds}s');
                        },
                      ),
                      IconButton(
                        tooltip: 'Delete',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () {
                          vault.trashNote(cur);
                          scope.session.changed();
                          setState(() => _selectedId = null);
                        },
                      ),
                    ],
                  ]),
                  TextField(
                    controller: _title,
                    readOnly: cur.isDeleted,
                    onChanged: (_) {
                      _edit();
                      setState(() {});
                    },
                    style: t.headlineSmall,
                    decoration: const InputDecoration(
                      hintText: 'Title',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                  const Divider(),
                  Expanded(
                    child: TextField(
                      controller: _body,
                      readOnly: cur.isDeleted,
                      onChanged: (_) => _edit(),
                      maxLines: null,
                      expands: true,
                      textAlignVertical: TextAlignVertical.top,
                      style: t.bodyLarge?.copyWith(height: 1.5),
                      decoration: const InputDecoration(
                        hintText: 'Write something private…',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                    ),
                  ),
                ]),
              ),
      ),
    ]);
  }
}
