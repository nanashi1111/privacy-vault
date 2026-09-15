import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:path/path.dart' as p;
import 'package:vault_core/vault_core.dart';

import '../services/app_config.dart';
import '../services/desktop_shell.dart';
import '../services/media_server.dart';
import '../services/session.dart';
import '../ui/app.dart';
import '../ui/screens/viewer_screen.dart' show ViewerScreen, configureVaultStreaming, debugActivePlayer;

/// Debug-only: `PV_SELFTEST_CLIPS=/dir` runs every file in /dir through a
/// throw-away vault + the loopback media server with the real libmpv
/// backend, prints one result line per file and exits (code = failures).
class PlaybackSelfTestApp extends StatefulWidget {
  const PlaybackSelfTestApp({super.key, required this.files});
  final List<String> files;

  @override
  State<PlaybackSelfTestApp> createState() => _PlaybackSelfTestAppState();
}

class _PlaybackSelfTestAppState extends State<PlaybackSelfTestApp> {
  Player? _player;
  VideoController? _controller;
  String _status = 'starting';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<String> _probe(String url, {bool audioOnly = false}) async {
    final player = Player(configuration: const PlayerConfiguration(logLevel: MPVLogLevel.warn));
    // PV_SELFTEST_LATE_VO=1 reproduces the old viewer: video output attached
    // after open() has started.
    final late = Platform.environment['PV_SELFTEST_LATE_VO'] != null;
    VideoController? controller = late ? null : VideoController(player);
    if (late) {
      Future.delayed(const Duration(milliseconds: 150), () {
        final c = VideoController(player);
        if (mounted) setState(() => _controller = c);
      });
    }
    setState(() {
      _player = player;
      _controller = controller;
    });
    final logs = <String>[];
    final done = Completer<String>();
    final sw = Stopwatch()..start();
    final subs = <StreamSubscription>[
      player.stream.width.listen((w) {
        if ((w ?? 0) > 0 && !done.isCompleted) {
          done.complete('OK ${w}x${player.state.height} in ${sw.elapsedMilliseconds}ms');
        }
      }),
      player.stream.error.listen((e) {
        if (!done.isCompleted) done.complete('ERROR $e');
      }),
      player.stream.log.listen((l) {
        logs.add('${l.prefix}: ${l.text.trim()}');
        if (l.text.contains('cache')) stdout.writeln('MPVLOG ${url.startsWith('http') ? 'vault' : 'direct'} ${l.prefix}: ${l.text.trim()}');
      }),
      player.stream.duration.listen((d) {
        if (d > Duration.zero && audioOnly && !done.isCompleted) {
          done.complete('OK audio ${d.inSeconds}s in ${sw.elapsedMilliseconds}ms');
        }
      }),
    ];
    if (url.startsWith('http')) await configureVaultStreaming(player);
    final opts = Platform.environment['PV_MPV_OPTS'];
    if (opts != null && url.startsWith('http')) {
      final native = player.platform as NativePlayer;
      for (final kv in opts.split(';').where((e) => e.contains('='))) {
        final i = kv.indexOf('=');
        await native.setProperty(kv.substring(0, i), kv.substring(i + 1));
      }
    }
    stdout.writeln('STEP open $url');
    if (controller != null) await controller.platform.future;
    unawaited(player.open(Media(url)));
    var r = await done.future.timeout(const Duration(seconds: 30), onTimeout: () => 'TIMEOUT');
    if (r.startsWith('OK') && !audioOnly) {
      // Must start playing from the beginning on its own (no seek needed).
      final p0 = player.state.position;
      await Future.delayed(const Duration(seconds: 3));
      final p1 = player.state.position;
      final ok = p1 - p0 >= const Duration(milliseconds: 2000);
      r = '$r; autoplay ${p0.inMilliseconds}→${p1.inMilliseconds}ms ${ok ? 'OK' : 'STALL'}'
          ' playing=${player.state.playing} buffering=${player.state.buffering}';
      if (!ok) r = 'FAIL $r';
    }
    if (r.startsWith('OK') && !audioOnly && Platform.environment['PV_SELFTEST_PLAY'] != null) {
      // Play for 8 s, then seek to the middle and check playback continues.
      await Future.delayed(const Duration(seconds: 8));
      final p1 = player.state.position;
      final dur = player.state.duration;
      final target = dur ~/ 2;
      final seekSw = Stopwatch()..start();
      await player.seek(target);
      var p2 = player.state.position;
      while (seekSw.elapsed < const Duration(seconds: 10) &&
          (p2 - target).abs() > const Duration(seconds: 5)) {
        await Future.delayed(const Duration(milliseconds: 100));
        p2 = player.state.position;
      }
      final seekMs = seekSw.elapsedMilliseconds;
      await Future.delayed(const Duration(seconds: 4));
      final p3 = player.state.position;
      final long = dur > const Duration(seconds: 30);
      final playedOk = p1 > (long ? const Duration(seconds: 5) : dur - const Duration(milliseconds: 500));
      final seekOk = !long || ((p2 - target).abs() <= const Duration(seconds: 5) && p3 > p2);
      r = '$r; played=${p1.inMilliseconds}ms/8s ${playedOk ? 'OK' : 'STALL'}; '
          'seek→${p2.inSeconds}s in ${seekMs}ms then ${p3.inSeconds}s ${seekOk ? 'OK' : 'FAIL'}';
      if (!playedOk || !seekOk) r = 'FAIL $r';
    }
    for (final s in subs) {
      await s.cancel();
    }
    setState(() {
      _player = null;
      _controller = null;
    });
    stdout.writeln('STEP result $r; disposing');
    await player.dispose();
    stdout.writeln('STEP disposed');
    return r.startsWith('OK') ? r : '$r :: ${logs.take(6).join(' | ')}';
  }

  /// Opens each file in the app's real ViewerScreen (session + media server)
  /// and checks that playback starts on its own.
  Future<void> _runViewer() async {
    final tmp = Directory.systemTemp.createTempSync('pvselftest');
    final config = AppConfig.inDirectory(tmp);
    final session = VaultSession(config);
    final c = await Vault.create(p.join(tmp.path, 'v'), 'selftest',
        passwordKdf: KdfParams.testing, recoveryKdf: KdfParams.testing);
    await session.adopt(c.vault, 'selftest');
    var failed = 0;
    for (final f in widget.files) {
      final item = await session.vault.importFile(f);
      if (item.kind != ItemKind.video) continue;
      final nav = _navKey.currentState!;
      final previous = debugActivePlayer.value;
      unawaited(nav.push(MaterialPageRoute(
        builder: (_) => AppScope(
          config: config,
          session: session,
          shell: DesktopShell(config, session),
          child: ViewerScreen(items: [item], initialIndex: 0),
        ),
      )));
      final sw = Stopwatch()..start();
      while ((debugActivePlayer.value == null || debugActivePlayer.value == previous) &&
          sw.elapsed < const Duration(seconds: 5)) {
        await Future.delayed(const Duration(milliseconds: 50));
      }
      final player = debugActivePlayer.value;
      var r = 'NO PLAYER';
      if (player != null) {
        while ((player.state.width ?? 0) == 0 && sw.elapsed < const Duration(seconds: 20)) {
          await Future.delayed(const Duration(milliseconds: 50));
        }
        final first = sw.elapsedMilliseconds;
        final p0 = player.state.position;
        await Future.delayed(const Duration(seconds: 3));
        final p1 = player.state.position;
        final dur = player.state.duration;
        final reachedEnd = dur > Duration.zero && p1 >= dur - const Duration(milliseconds: 300);
        final ok = (player.state.width ?? 0) > 0 && (p1 - p0 >= const Duration(seconds: 2) || reachedEnd);
        r = '${ok ? 'OK' : 'FAIL'} frame@${first}ms ${player.state.width}x${player.state.height} '
            'pos ${p0.inMilliseconds}→${p1.inMilliseconds}ms playing=${player.state.playing}';
        if (!ok) failed++;
      } else {
        failed++;
      }
      stdout.writeln('SELFTEST viewer ${p.basename(f).padRight(28)} $r');
      nav.pop();
      await Future.delayed(const Duration(milliseconds: 500));
    }
    await session.lock();
    tmp.deleteSync(recursive: true);
    stdout.writeln('SELFTEST DONE failed=$failed/${widget.files.length}');
    await stdout.flush();
    exit(failed);
  }

  Future<void> _run() async {
    if (Platform.environment['PV_SELFTEST_VIEWER'] != null) return _runViewer();
    if (Platform.environment['PV_SELFTEST_PROTECT'] != null) {
      // Same as the real app while unlocked: hide window from capture.
      await const MethodChannel('privacy_vault/native').invokeMethod('setContentProtection', true);
      stdout.writeln('STEP content protection ON');
    }
    final tmp = Directory.systemTemp.createTempSync('pvselftest');
    final c = await Vault.create(p.join(tmp.path, 'v'), 'selftest',
        passwordKdf: KdfParams.testing, recoveryKdf: KdfParams.testing);
    final server = await MediaServer.start(c.vault.path, c.vault.exportKeyForTrustedIsolate());
    var failed = 0;
    final lines = <String>[];
    for (final f in widget.files) {
      setState(() => _status = p.basename(f));
      stdout.writeln('STEP import $f');
      final item = await c.vault.importFile(f);
      final audio = item.kind == ItemKind.audio;
      final viaVault = await _probe(server.urlFor(item).toString(), audioOnly: audio);
      final direct = await _probe(Uri.file(f).toString(), audioOnly: audio);
      if (!viaVault.startsWith('OK')) failed++;
      final line = 'SELFTEST ${p.basename(f).padRight(28)} kind=${item.kind.name.padRight(7)} '
          'vault=[$viaVault] direct=[${direct.split(' :: ').first}]';
      lines.add(line);
      stdout.writeln(line);
    }
    server.stop();
    c.vault.lock();
    tmp.deleteSync(recursive: true);
    stdout.writeln('SELFTEST DONE failed=$failed/${widget.files.length}');
    await stdout.flush();
    exit(failed);
  }

  final _navKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) => MaterialApp(
        navigatorKey: _navKey,
        home: Scaffold(
          body: Column(children: [
            Text('Playback self-test: $_status'),
            Expanded(
              child: _controller == null || _player == null
                  ? const SizedBox()
                  : Video(controller: _controller!),
            ),
          ]),
        ),
      );
}
