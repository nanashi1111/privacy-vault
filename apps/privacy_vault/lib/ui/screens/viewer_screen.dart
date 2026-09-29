import 'dart:async';
import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vault_core/vault_core.dart';

import '../../services/session.dart';
import '../app.dart';
import '../widgets.dart';

/// Full-window viewer with ←/→ navigation. Images are decrypted in memory;
/// audio/video stream through the loopback media server (no plaintext on
/// disk); text is decoded in memory; other types offer export / open-with.
class ViewerScreen extends StatefulWidget {
  const ViewerScreen({super.key, required this.items, required this.initialIndex});
  final List<VaultItem> items;
  final int initialIndex;

  @override
  State<ViewerScreen> createState() => _ViewerScreenState();
}

class _ViewerScreenState extends State<ViewerScreen> {
  late int _index = widget.initialIndex.clamp(0, widget.items.length - 1);
  bool _info = false;
  final _focus = FocusNode();

  VaultItem get item => widget.items[_index];

  void _step(int d) {
    final n = (_index + d).clamp(0, widget.items.length - 1);
    if (n != _index) setState(() => _index = n);
  }

  @override
  Widget build(BuildContext context) {
    final session = AppScope.of(context).session;
    if (!session.isUnlocked) return const Scaffold();
    return KeyboardListener(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: (e) {
        if (e is! KeyDownEvent) return;
        if (e.logicalKey == LogicalKeyboardKey.arrowRight) _step(1);
        if (e.logicalKey == LogicalKeyboardKey.arrowLeft) _step(-1);
        if (e.logicalKey == LogicalKeyboardKey.escape) Navigator.pop(context);
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text(item.name, overflow: TextOverflow.ellipsis),
          actions: [
            Center(
              child: Text('${_index + 1} / ${widget.items.length}',
                  style: const TextStyle(color: Colors.white70)),
            ),
            IconButton(
              tooltip: 'Info',
              icon: const Icon(Icons.info_outline),
              onPressed: () => setState(() => _info = !_info),
            ),
            IconButton(
              tooltip: 'Export…',
              icon: const Icon(Icons.file_download_outlined),
              onPressed: () async {
                final dir = await getDirectoryPath(confirmButtonText: 'Export here');
                if (dir == null) return;
                await session.exportItems([item], dir);
                if (context.mounted) toast(context, 'Exported to $dir');
              },
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: Row(children: [
          Expanded(
            child: Stack(children: [
              Positioned.fill(
                child: KeyedSubtree(key: ValueKey(item.id), child: _body(session, item)),
              ),
              if (_index > 0)
                Positioned(
                  left: 8,
                  top: 0,
                  bottom: 0,
                  child: Center(child: _NavButton(icon: Icons.chevron_left, onTap: () => _step(-1))),
                ),
              if (_index < widget.items.length - 1)
                Positioned(
                  right: 8,
                  top: 0,
                  bottom: 0,
                  child: Center(child: _NavButton(icon: Icons.chevron_right, onTap: () => _step(1))),
                ),
            ]),
          ),
          if (_info) SizedBox(width: 280, child: _InfoPanel(item: item)),
        ]),
      ),
    );
  }

  Widget _body(VaultSession session, VaultItem item) => switch (item.kind) {
        ItemKind.image => _ImageView(session: session, item: item),
        ItemKind.video || ItemKind.audio => _MediaView(session: session, item: item),
        ItemKind.text => _TextView(session: session, item: item),
        _ => _Unsupported(session: session, item: item),
      };
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.black45,
        shape: const CircleBorder(),
        child: IconButton(icon: Icon(icon, color: Colors.white, size: 30), onPressed: onTap),
      );
}

class _ImageView extends StatefulWidget {
  const _ImageView({required this.session, required this.item});
  final VaultSession session;
  final VaultItem item;
  @override
  State<_ImageView> createState() => _ImageViewState();
}

class _ImageViewState extends State<_ImageView> {
  late final Future<Uint8List> _bytes = widget.session.vault.readItemBytes(widget.item);

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _bytes,
        builder: (context, snap) {
          if (snap.hasError) return _Error('Could not decrypt: ${snap.error}');
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          return InteractiveViewer(
            maxScale: 8,
            child: Center(
              child: Image.memory(
                snap.data!,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) =>
                    const _Error('This image format cannot be displayed here. Use Export or Open with.'),
              ),
            ),
          );
        },
      );
}

/// Debug-only hook: the player of the media view currently on screen, used
/// by the playback self-test to exercise the real viewer code path.
final debugActivePlayer = ValueNotifier<Player?>(null);

class _MediaView extends StatefulWidget {
  const _MediaView({required this.session, required this.item});
  final VaultSession session;
  final VaultItem item;
  @override
  State<_MediaView> createState() => _MediaViewState();
}

class _MediaViewState extends State<_MediaView> {
  late final Player _player = Player(
    configuration: PlayerConfiguration(
      title: 'Privacy Vault',
      logLevel: kDebugMode ? MPVLogLevel.warn : MPVLogLevel.error,
    ),
  );
  // Created eagerly (not `late`-on-first-build): libmpv's video output must
  // exist before open(), otherwise mpv fails with "No render context set"
  // and shows no picture until the user seeks.
  late final VideoController _controller;
  StreamSubscription<String>? _errSub;
  final List<StreamSubscription<Object?>> _debugSubs = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = VideoController(_player);
    if (kDebugMode) {
      debugActivePlayer.value = _player;
      _debugSubs.addAll([
        _player.stream.buffering.listen((b) => debugPrint('player buffering=$b pos=${_player.state.position}')),
        _player.stream.playing.listen((p) => debugPrint('player playing=$p pos=${_player.state.position}')),
        _player.stream.completed.listen((c) => debugPrint('player completed=$c')),
        _player.stream.log.listen((l) => debugPrint('mpv ${l.level} ${l.prefix}: ${l.text.trim()}')),
      ]);
    }
    _errSub = _player.stream.error.listen((e) {
      debugPrint('player error: $e');
      if (mounted && (_player.state.width ?? 0) == 0 && _player.state.duration == Duration.zero) {
        setState(() => _error = e);
      }
    });
    _open();
  }

  Future<void> _open() async {
    final url = widget.session.media?.urlFor(widget.item);
    if (url == null) return;
    await configureVaultStreaming(_player);
    // Wait until the native video output is fully attached before loading.
    try {
      await _controller.platform.future;
    } catch (_) {
      // Audio-only fallback: no video output on this platform.
    }
    if (mounted) await _player.open(Media(url.toString()));
  }

  @override
  void dispose() {
    if (debugActivePlayer.value == _player) debugActivePlayer.value = null;
    _errSub?.cancel();
    for (final s in _debugSubs) {
      s.cancel();
    }
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.session.media == null) return const _Error('Media server not running');
    if (_error != null) {
      return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        _Error('This file could not be played here.\n$_error'),
        const SizedBox(height: 12),
        _Unsupported(session: widget.session, item: widget.item),
      ]);
    }
    if (widget.item.kind == ItemKind.audio) {
      return Column(children: [
        const Expanded(child: Center(child: Icon(Icons.music_note, size: 96, color: Colors.white54))),
        SizedBox(height: 120, child: Video(controller: _controller)),
      ]);
    }
    return Video(controller: _controller);
  }
}

/// Poorly interleaved files (e.g. macOS screen recordings) make the demuxer
/// jump back and forth between audio and video every few KB. Over HTTP every
/// backward jump is a new request; a large byte buffer lets mpv serve those
/// jumps from memory (1000+ requests per 8 s → 5, and smooth seeking).
/// The demuxer cache stays in RAM only.
Future<void> configureVaultStreaming(Player player) async {
  final p = player.platform;
  if (p is NativePlayer) {
    await p.setProperty('stream-buffer-size', '32MiB');
    // Never spill decrypted stream data into an on-disk cache file.
    await p.setProperty('cache-on-disk', 'no');
  }
}

class _TextView extends StatefulWidget {
  const _TextView({required this.session, required this.item});
  final VaultSession session;
  final VaultItem item;
  @override
  State<_TextView> createState() => _TextViewState();
}

class _TextViewState extends State<_TextView> {
  static const _max = 4 * 1024 * 1024;
  late final Future<String> _text = () async {
    final r = widget.session.vault.openItem(widget.item);
    try {
      final bytes = r.readRange(0, _max);
      final s = utf8.decode(bytes, allowMalformed: true);
      return r.length > _max ? '$s\n\n… (truncated — export to see the full file)' : s;
    } finally {
      r.close();
    }
  }();

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _text,
        builder: (context, snap) {
          if (snap.hasError) return _Error('${snap.error}');
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          return Container(
            color: Theme.of(context).colorScheme.surface,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: SelectableText(snap.data!,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 13, height: 1.45)),
            ),
          );
        },
      );
}

class _Unsupported extends StatelessWidget {
  const _Unsupported({required this.session, required this.item});
  final VaultSession session;
  final VaultItem item;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(iconForKind(item.kind), size: 64, color: colorForKind(item.kind, Theme.of(context).colorScheme)),
            const SizedBox(height: 12),
            Text(item.name, style: Theme.of(context).textTheme.titleMedium),
            Text(formatBytes(item.size)),
            const SizedBox(height: 16),
            const Text('No built-in preview for this file type.'),
            const SizedBox(height: 16),
            FilledButton.icon(
              icon: const Icon(Icons.open_in_new),
              label: const Text('Open with default app…'),
              onPressed: () async {
                final ok = await confirm(context,
                    title: 'Open with another app?',
                    message: 'A temporary decrypted copy will be created and deleted when the vault '
                        'locks. The other app may keep its own copies.',
                    ok: 'Open');
                if (!ok) return;
                final path = await session.exportToTemp(item);
                await launchUrl(Uri.file(path));
              },
            ),
          ]),
        ),
      ),
    );
  }
}

class _InfoPanel extends StatelessWidget {
  const _InfoPanel({required this.item});
  final VaultItem item;
  @override
  Widget build(BuildContext context) {
    final vault = AppScope.of(context).session.vault;
    Widget row(String k, String v) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k, style: Theme.of(context).textTheme.labelSmall),
            SelectableText(v),
          ]),
        );
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainer,
      padding: const EdgeInsets.all(20),
      child: ListView(children: [
        row('Name', item.name),
        row('Size', '${formatBytes(item.size)} (${item.size} bytes)'),
        row('Type', item.kind.name),
        if (item.width != null) row('Dimensions', '${item.width} × ${item.height}'),
        row('Folder', vault.folderById(item.folderId)?.name ?? 'All files'),
        row('Added', formatDate(item.addedAt)),
        if (item.modifiedAt != null) row('Original modified', formatDate(item.modifiedAt!)),
        row('Encryption', 'ChaCha20-Poly1305, 64 KiB chunks, per-file key (HKDF)'),
      ]),
    );
  }
}

class _Error extends StatelessWidget {
  const _Error(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, style: const TextStyle(color: Colors.white70), textAlign: TextAlign.center),
        ),
      );
}
