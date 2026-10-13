import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:privacy_vault/services/media_server.dart';
import 'package:vault_core/vault_core.dart';

const src = String.fromEnvironment('PERF_FILE');

void main() {
  test('media server throughput', () async {
    if (src.isEmpty) return;
    final tmp = Directory.systemTemp.createTempSync('msperf');
    final c = await Vault.create(p.join(tmp.path, 'v'), 'pw', passwordKdf: KdfParams.testing, recoveryKdf: KdfParams.testing);
    var sw = Stopwatch()..start();
    final item = await c.vault.importFile(src);
    print('import ${item.size >> 20} MB in ${sw.elapsedMilliseconds} ms');
    final server = await MediaServer.start(c.vault.path, c.vault.exportKeyForTrustedIsolate());
    final client = HttpClient();
    Future<void> fetch(String range, {int limit = 1 << 62}) async {
      final sw = Stopwatch()..start();
      final req = await client.getUrl(server.urlFor(item));
      req.headers.set('Range', range);
      final res = await req.close();
      var n = 0;
      await for (final b in res) {
        n += b.length;
        if (n >= limit) break;
      }
      print('$range -> ${n >> 10} KB in ${sw.elapsedMilliseconds} ms (${(n / 1048576 / (sw.elapsedMilliseconds / 1000)).toStringAsFixed(1)} MB/s)');
    }
    // Simulate mpv: connection 1 stays open (slow reader) while it seeks.
    final r1 = await (await client.getUrl(server.urlFor(item))..headers.set('Range', 'bytes=0-')).close();
    var got1 = 0;
    final sub1 = r1.listen((b) => got1 += b.length);
    sub1.pause();
    await Future.delayed(const Duration(milliseconds: 200));
    await fetch('bytes=${item.size - 852096}-');
    await fetch('bytes=22489-', limit: 4 << 20);
    print('conn1 got ${got1 >> 10} KB');
    await sub1.cancel();
    await fetch('bytes=${item.size - 852096}-');
    await fetch('bytes=0-', limit: 64 << 20);
    await fetch('bytes=${item.size ~/ 2}-', limit: 16 << 20);
    server.stop();
    c.vault.lock();
    tmp.deleteSync(recursive: true);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
