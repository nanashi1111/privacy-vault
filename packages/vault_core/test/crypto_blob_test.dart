import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:vault_core/vault_core.dart';

Uint8List hex(String s) {
  s = s.replaceAll(RegExp(r'\s'), '');
  return Uint8List.fromList(
      List.generate(s.length ~/ 2, (i) => int.parse(s.substring(i * 2, i * 2 + 2), radix: 16)));
}

String toHex(List<int> b) => b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

void main() {
  group('primitives', () {
    test('ChaCha20-Poly1305 RFC 8439 §2.8.2', () {
      final key = hex('808182838485868788898a8b8c8d8e8f909192939495969798999a9b9c9d9e9f');
      final nonce = hex('070000004041424344454647');
      final aad = hex('50515253c0c1c2c3c4c5c6c7');
      final pt = utf8.encode(
          "Ladies and Gentlemen of the class of '99: If I could offer you only one tip for the future, sunscreen would be it.");
      final sealed = VaultCrypto.seal(key, nonce, Uint8List.fromList(pt), aad);
      expect(toHex(sealed.sublist(sealed.length - 16)), '1ae10b594f09e26a7e902ecbd0600691');
      expect(toHex(sealed.sublist(0, 16)), 'd31a8d34648e60db7b86afbc53ef7ec2');
      expect(VaultCrypto.open(key, nonce, sealed, aad), pt);
    });

    test('AEAD rejects tampering / wrong aad', () {
      final key = VaultCrypto.randomBytes(32);
      final nonce = VaultCrypto.randomBytes(12);
      final s = VaultCrypto.seal(key, nonce, Uint8List.fromList([1, 2, 3]));
      final bad = Uint8List.fromList(s)..[0] ^= 1;
      expect(() => VaultCrypto.open(key, nonce, bad), throwsA(isA<VaultCorruptedException>()));
      expect(() => VaultCrypto.open(key, nonce, s, Uint8List.fromList([9])),
          throwsA(isA<VaultCorruptedException>()));
      expect(VaultCrypto.open(key, nonce, VaultCrypto.seal(key, nonce, Uint8List(0))), isEmpty);
    });

    test('Argon2id reference vector (password/somesalt m=64MiB t=2 p=1)', () {
      final out = VaultCrypto.argon2id(
          utf8.encode('password'), utf8.encode('somesalt'),
          memoryKiB: 65536, iterations: 2, parallelism: 1);
      expect(toHex(out), '09316115d5cf24ed5a15a31a3ba326e5cf32edc24702987c02b6566f61913cf7');
    });

    test('recovery code format + normalization', () {
      final c = RecoveryCode.generate();
      expect(c, matches(RegExp(r'^([0-9A-Z]{4}-){7}[0-9A-Z]{4}$')));
      expect(RecoveryCode.looksValid(c.toLowerCase().replaceAll('-', ' ')), isTrue);
      expect(RecoveryCode.normalize('ab-cd oil'), 'ABCD011');
    });

    test('randomId is a v4 uuid', () {
      expect(randomId(), matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
    });
  });

  group('blob', () {
    final key = VaultCrypto.randomBytes(32);
    final rng = Random(42);
    Uint8List data(int n) => Uint8List.fromList(List.generate(n, (_) => rng.nextInt(256)));

    for (final n in [0, 1, 65535, 65536, 65537, 3 * 65536, 200000]) {
      test('roundtrip $n bytes + random ranges', () {
        final d = data(n);
        final blob = BlobCodec.encryptBytes(key, d);
        expect(BlobCodec.decryptBytes(key, blob), d);
        final dir = Directory.systemTemp.createTempSync('pvb');
        final f = File('${dir.path}/b.pvb')..writeAsBytesSync(blob);
        final r = BlobReader.open(key, f.path);
        expect(r.length, n);
        for (var i = 0; i < 20 && n > 0; i++) {
          final s = rng.nextInt(n), c = rng.nextInt(100000);
          expect(r.readRange(s, c), d.sublist(s, min(n, s + c)));
        }
        r.close();
        dir.deleteSync(recursive: true);
      });
    }

    test('file encrypt/decrypt via disk', () {
      final dir = Directory.systemTemp.createTempSync('pvb');
      final d = data(300000);
      File('${dir.path}/in').writeAsBytesSync(d);
      var progress = 0;
      final n = BlobCodec.encryptFile(key, '${dir.path}/in', '${dir.path}/x.pvb',
          onProgress: (p) => progress = p);
      expect(n, d.length);
      expect(progress, d.length);
      expect(File('${dir.path}/x.pvb.part').existsSync(), isFalse);
      BlobReader.open(key, '${dir.path}/x.pvb')
        ..decryptToFile('${dir.path}/out')
        ..close();
      expect(File('${dir.path}/out').readAsBytesSync(), d);
      dir.deleteSync(recursive: true);
    });

    test('detects bit flip, truncation, chunk swap, wrong key', () {
      final d = data(3 * 65536 + 10);
      final blob = BlobCodec.encryptBytes(key, d);
      Matcher bad = throwsA(isA<VaultException>());

      final flipped = Uint8List.fromList(blob)..[100000] ^= 0x80;
      expect(() => BlobCodec.decryptBytes(key, flipped), bad);

      // Drop the final chunk: previous chunk is not flagged final.
      const stride = 65536 + 16;
      final truncated = Uint8List.sublistView(blob, 0, 32 + 3 * stride);
      expect(() => BlobCodec.decryptBytes(key, truncated), bad);

      final swapped = Uint8List.fromList(blob);
      swapped.setRange(32, 32 + stride, blob, 32 + stride);
      swapped.setRange(32 + stride, 32 + 2 * stride, blob, 32);
      expect(() => BlobCodec.decryptBytes(key, swapped), bad);

      final headerTampered = Uint8List.fromList(blob)..[20] ^= 1;
      expect(() => BlobCodec.decryptBytes(key, headerTampered), bad);

      expect(() => BlobCodec.decryptBytes(VaultCrypto.randomBytes(32), blob), bad);
      expect(() => BlobCodec.decryptBytes(key, Uint8List(10)), bad);
    });
  });
}
