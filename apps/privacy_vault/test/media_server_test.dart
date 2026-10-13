import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:privacy_vault/services/media_server.dart';
import 'package:vault_core/vault_core.dart';

void main() {
  test('media server serves full and ranged content', () async {
    final tmp = Directory.systemTemp.createTempSync('ms');
    final c = await Vault.create(p.join(tmp.path, 'v'), 'pw', passwordKdf: KdfParams.testing, recoveryKdf: KdfParams.testing);
    final data = Uint8List.fromList(List.generate(700000, (i) => i * 7 % 256));
    final item = await c.vault.importBytes('clip one.mov', data);
    final server = await MediaServer.start(c.vault.path, c.vault.exportKeyForTrustedIsolate());
    final url = server.urlFor(item);
    print(url);
    final client = HttpClient();
    Future<(int, Map<String, String>, List<int>)> get(String? range, {String method = 'GET'}) async {
      final req = await client.openUrl(method, url);
      if (range != null) req.headers.set('Range', range);
      final res = await req.close();
      final body = await res.fold<List<int>>([], (a, b) => a..addAll(b));
      final h = <String, String>{};
      res.headers.forEach((k, v) => h[k] = v.join(','));
      return (res.statusCode, h, body);
    }
    var r = await get(null);
    print('${r.$1} ${r.$2}');
    expect(r.$1, 200);
    expect(r.$3, data);
    r = await get('bytes=0-');
    print('${r.$1} ${r.$2}');
    expect(r.$1, 206);
    expect(r.$3.length, data.length);
    r = await get('bytes=100000-100009');
    expect(r.$3, data.sublist(100000, 100010));
    r = await get('bytes=-10');
    expect(r.$3, data.sublist(data.length - 10));
    r = await get(null, method: 'HEAD');
    print('HEAD ${r.$1} ${r.$2}');
    server.stop();
    c.vault.lock();
  });
}
