import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:vault_core/vault_core.dart';

/// Loopback HTTP server that streams decrypted vault items with Range
/// support, so the video player can seek without any plaintext touching disk.
///
/// Runs in its own isolate (decryption never blocks the UI). Bound to
/// 127.0.0.1 on a random port; every URL carries a 128-bit random token.
/// Killed — together with its copy of the master key — when the vault locks.
class MediaServer {
  MediaServer._(this._isolate, this.port, this._token, this._control);

  final Isolate _isolate;
  final int port;
  final String _token;
  final SendPort _control;

  static Future<MediaServer> start(String vaultDir, Uint8List masterKey) async {
    final ready = ReceivePort();
    final token = _hex(VaultCrypto.randomBytes(16));
    final iso = await Isolate.spawn(
      _serverMain,
      [ready.sendPort, vaultDir, Uint8List.fromList(masterKey), token],
      debugName: 'media-server',
      errorsAreFatal: false,
    );
    final msg = await ready.first as List;
    return MediaServer._(iso, msg[0] as int, token, msg[1] as SendPort);
  }

  Uri urlFor(VaultItem item) => Uri.parse(
      'http://127.0.0.1:$port/$_token/${item.id}/${Uri.encodeComponent(item.name)}');

  void stop() {
    _control.send('stop');
    _isolate.kill(priority: Isolate.beforeNextEvent);
  }
}

String _hex(Uint8List b) => b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

const _mime = {
  'mp4': 'video/mp4', 'm4v': 'video/mp4', 'mov': 'video/quicktime',
  'mkv': 'video/x-matroska', 'webm': 'video/webm', 'avi': 'video/x-msvideo',
  'wmv': 'video/x-ms-wmv', 'flv': 'video/x-flv', '3gp': 'video/3gpp',
  'mpg': 'video/mpeg', 'mpeg': 'video/mpeg', 'ts': 'video/mp2t', 'm2ts': 'video/mp2t',
  'mts': 'video/mp2t', 'ogv': 'video/ogg',
  'mp3': 'audio/mpeg', 'm4a': 'audio/mp4', 'aac': 'audio/aac', 'wav': 'audio/wav',
  'flac': 'audio/flac', 'ogg': 'audio/ogg', 'opus': 'audio/opus',
  'pdf': 'application/pdf', 'jpg': 'image/jpeg', 'jpeg': 'image/jpeg',
  'png': 'image/png', 'gif': 'image/gif', 'webp': 'image/webp',
};

Future<void> _serverMain(List args) async {
  final ready = args[0] as SendPort;
  final dir = args[1] as String;
  final key = args[2] as Uint8List;
  final token = args[3] as String;
  final control = ReceivePort();
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  control.listen((m) async {
    if (m == 'stop') {
      VaultCrypto.wipe(key);
      await server.close(force: true);
      control.close();
    }
  });
  ready.send([server.port, control.sendPort]);

  final idPattern = RegExp(r'^[0-9a-f-]{36}$');
  server.listen((req) => _handle(req, dir, key, token, idPattern));
}

Stream<List<int>> _chunks(BlobReader reader, int start, int end) async* {
  var pos = start;
  final step = reader.chunkSize;
  while (pos <= end) {
    final n = (end - pos + 1).clamp(0, step - (pos % step));
    yield reader.readRange(pos, n);
    pos += n;
  }
}

Future<void> _handle(HttpRequest req, String dir, Uint8List key, String token, RegExp idPattern) async {
  {
    final res = req.response;
    try {
      final seg = req.uri.pathSegments;
      if (seg.length < 2 ||
          !VaultCrypto.constantTimeEquals(seg[0].codeUnits, token.codeUnits) ||
          !idPattern.hasMatch(seg[1])) {
        res.statusCode = HttpStatus.notFound;
        await res.close();
        return;
      }
      final file = p.join(dir, VaultItem.blobPathFor(seg[1]));
      if (!File(file).existsSync()) {
        res.statusCode = HttpStatus.notFound;
        await res.close();
        return;
      }
      final reader = BlobReader.open(key, file);
      try {
        final len = reader.length;
        var start = 0, end = len - 1;
        final range = req.headers.value(HttpHeaders.rangeHeader);
        if (Platform.environment['PV_MEDIA_LOG'] != null) {
          stdout.writeln('MEDIA ${DateTime.now().toIso8601String().substring(17)} ${req.method} range=$range');
        }
        final ext = seg.length > 2 ? p.extension(seg[2]).replaceFirst('.', '').toLowerCase() : '';
        res.headers
          ..set(HttpHeaders.acceptRangesHeader, 'bytes')
          ..set(HttpHeaders.contentTypeHeader, _mime[ext] ?? 'application/octet-stream')
          ..set(HttpHeaders.cacheControlHeader, 'no-store');
        if (range != null) {
          final m = RegExp(r'bytes=(\d*)-(\d*)').firstMatch(range);
          if (m != null) {
            if (m[1]!.isEmpty && m[2]!.isNotEmpty) {
              start = (len - int.parse(m[2]!)).clamp(0, len);
            } else {
              start = int.tryParse(m[1]!) ?? 0;
              if (m[2]!.isNotEmpty) end = int.parse(m[2]!).clamp(0, len - 1);
            }
          }
          if (start >= len || start > end) {
            res.statusCode = HttpStatus.requestedRangeNotSatisfiable;
            res.headers.set(HttpHeaders.contentRangeHeader, 'bytes */$len');
            await res.close();
            return;
          }
          res.statusCode = HttpStatus.partialContent;
          res.headers.set(HttpHeaders.contentRangeHeader, 'bytes $start-$end/$len');
        }
        final count = len == 0 ? 0 : end - start + 1;
        res.contentLength = count;
        if (req.method == 'HEAD') {
          await res.close();
          return;
        }
        // addStream applies socket backpressure and cancels the generator
        // as soon as the client disconnects (players drop the connection
        // on every seek) — otherwise abandoned responses keep decrypting
        // the rest of the file and starve new requests.
        if (count > 0) await res.addStream(_chunks(reader, start, end));
        await res.close();
      } finally {
        reader.close();
      }
    } catch (e) {
      // Usually the player dropped the connection (seek); anything else is
      // a bug or a corrupt blob — log it so playback stalls are diagnosable.
      if (e is! SocketException && e is! HttpException) {
        stdout.writeln('MEDIA ERROR ${req.method} ${req.headers.value(HttpHeaders.rangeHeader)}: $e');
      }
      try {
        await res.close();
      } catch (_) {}
    }
  }
}
