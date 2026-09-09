import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:pointycastle/export.dart' as pc;
import 'package:test/test.dart';
import 'package:vault_core/vault_core.dart';

const fast = KdfParams.testing;

Future<VaultCreation> newVault(String dir, [String pw = 'correct horse']) =>
    Vault.create(dir, pw, passwordKdf: fast, recoveryKdf: fast);

void main() {
  late Directory tmp;
  late String vdir;
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('pv');
    vdir = p.join(tmp.path, 'vault');
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  test('create → lock → unlock; wrong password rejected; no plaintext secrets', () async {
    final c = await newVault(vdir);
    c.vault.createNote(title: 'secret title', content: 'top secret body');
    c.vault.createFolder('Tax 2026');
    c.vault.save();
    c.vault.lock();

    // Nothing user-identifiable on disk in clear.
    for (final f in Directory(vdir).listSync(recursive: true).whereType<File>()) {
      final s = latin1.decode(f.readAsBytesSync());
      expect(s.contains('secret'), isFalse, reason: f.path);
      expect(s.contains('Tax 2026'), isFalse, reason: f.path);
    }
    final header = File(p.join(vdir, 'vault.json')).readAsStringSync();
    expect(header.contains('hash'), isFalse);

    await expectLater(Vault.unlock(vdir, 'wrong'), throwsA(isA<WrongCredentialsException>()));
    final v = await Vault.unlock(vdir, 'correct horse');
    expect(await v.verifyPassword('correct horse'), isTrue);
    expect(await v.verifyPassword('nope'), isFalse);
    expect(v.index.notes.single.content, 'top secret body');
    expect(v.index.folders.single.name, 'Tax 2026');
    v.lock();
    expect(() => v.save(), throwsA(isA<VaultLockedException>()));
  });

  test('recovery code unlocks and allows password reset without data loss', () async {
    final c = await newVault(vdir);
    final item = await c.vault.importBytes('a.txt', Uint8List.fromList(utf8.encode('hello')));
    c.vault.save();
    c.vault.lock();

    final v = await Vault.unlockWithRecoveryCode(vdir, c.recoveryCode.toLowerCase());
    await v.changePassword('new pass', kdf: fast);
    v.lock();
    await expectLater(Vault.unlock(vdir, 'correct horse'), throwsA(isA<WrongCredentialsException>()));
    final v2 = await Vault.unlock(vdir, 'new pass');
    expect(utf8.decode(await v2.readItemBytes(v2.itemById(item.id)!)), 'hello');

    final code2 = await v2.resetRecoveryCode(kdf: fast);
    v2.lock();
    await expectLater(Vault.unlockWithRecoveryCode(vdir, c.recoveryCode),
        throwsA(isA<WrongCredentialsException>()));
    (await Vault.unlockWithRecoveryCode(vdir, code2)).lock();
  });

  test('device key slot', () async {
    final c = await newVault(vdir);
    final kek = c.vault.enrollDeviceKey();
    expect(c.vault.hasDeviceKey, isTrue);
    c.vault.lock();
    final v = await Vault.unlockWithDeviceKey(vdir, kek);
    await expectLater(Vault.unlockWithDeviceKey(vdir, VaultCrypto.randomBytes(32)),
        throwsA(isA<WrongCredentialsException>()));
    v.removeDeviceKey();
    v.lock();
    await expectLater(Vault.unlockWithDeviceKey(vdir, kek), throwsA(isA<WrongCredentialsException>()));
  });

  test('slots cannot be transplanted between vaults', () async {
    final a = await newVault(vdir, 'pw');
    a.vault.lock();
    final other = p.join(tmp.path, 'other');
    (await newVault(other, 'pw')).vault.lock();
    // Copy vault A's slots into B's header (keeping B's id).
    final ha = jsonDecode(File(p.join(vdir, 'vault.json')).readAsStringSync()) as Map;
    final hb = jsonDecode(File(p.join(other, 'vault.json')).readAsStringSync()) as Map;
    hb['slots'] = ha['slots'];
    File(p.join(other, 'vault.json')).writeAsStringSync(jsonEncode(hb));
    await expectLater(Vault.unlock(other, 'pw'), throwsA(isA<WrongCredentialsException>()));
  });

  test('import / export file roundtrip with progress', () async {
    final c = await newVault(vdir);
    final src = File(p.join(tmp.path, 'video.mp4'));
    final data = Uint8List.fromList(List.generate(3 * 1024 * 1024 + 7, (i) => i * 31 % 251));
    src.writeAsBytesSync(data);
    var last = 0;
    final item = await c.vault.importFile(src.path, onProgress: (d, t) => last = d);
    expect(last, data.length);
    expect(item.kind, ItemKind.video);
    expect(src.existsSync(), isTrue, reason: 'import never deletes the original');
    c.vault.save();
    final out = p.join(tmp.path, 'out.mp4');
    await c.vault.exportItem(item, out);
    expect(File(out).readAsBytesSync(), data);
    final r = c.vault.openItem(item);
    expect(r.readRange(1000000, 10), data.sublist(1000000, 1000010));
    r.close();
    c.vault.lock();
  });

  test('index falls back to .bak; never silently empty', () async {
    final c = await newVault(vdir);
    c.vault.createNote(title: 'v1');
    c.vault.save();
    c.vault.createNote(title: 'v2');
    c.vault.save(); // .bak now holds the 1-note version
    c.vault.lock();

    final idx = File(p.join(vdir, Vault.indexFileName));
    idx.writeAsBytesSync(idx.readAsBytesSync().sublist(0, 40)); // simulate torn write
    final v = await Vault.unlock(vdir, 'correct horse');
    expect(v.index.notes.map((n) => n.title), ['v1']);
    v.lock();

    idx.writeAsBytesSync([1, 2, 3]);
    File('${idx.path}.bak').writeAsBytesSync([4, 5, 6]);
    await expectLater(Vault.unlock(vdir, 'correct horse'), throwsA(isA<VaultCorruptedException>()));
  });

  test('vault cannot be opened twice', () async {
    final c = await newVault(vdir);
    await expectLater(Vault.unlock(vdir, 'correct horse'), throwsA(isA<VaultInUseException>()));
    c.vault.lock();
    (await Vault.unlock(vdir, 'correct horse')).lock();
  });

  test('create refuses non-empty folder', () async {
    Directory(vdir).createSync();
    File(p.join(vdir, 'doc.txt')).writeAsStringSync('x');
    await expectLater(newVault(vdir), throwsA(isA<VaultNotFoundException>()));
  });

  test('folders, trash, restore, purge, expiry', () async {
    final v = (await newVault(vdir)).vault;
    final a = v.createFolder('A');
    final b = v.createFolder('B', parentId: a.id);
    final i1 = await v.importBytes('1.jpg', Uint8List(5), folderId: b.id);
    final i2 = await v.importBytes('2.pdf', Uint8List(5));
    expect(v.moveFolder(a, b.id), isFalse);
    expect(v.deleteFolder(a), 1);
    expect(v.index.folders, isEmpty);
    expect(v.trashedItems.single.id, i1.id);
    v.restoreItems([i1]);
    expect(i1.folderId, isNull, reason: 'folder gone → restored to root');
    v.trashItems([i2]);
    i2.deletedAt = DateTime.now().subtract(const Duration(days: 40));
    expect(v.purgeExpired(const Duration(days: 30)), 1);
    expect(File(p.join(vdir, i2.blobPath)).existsSync(), isFalse);
    v.lock();
  });

  test('verify detects missing / corrupt blobs and orphans', () async {
    final v = (await newVault(vdir)).vault;
    final a = await v.importBytes('a', Uint8List(100));
    final b = await v.importBytes('b', Uint8List(100));
    await v.importBytes('c', Uint8List(100));
    File(p.join(vdir, a.blobPath)).deleteSync();
    final bf = File(p.join(vdir, b.blobPath));
    final bytes = bf.readAsBytesSync()..[50] ^= 1;
    bf.writeAsBytesSync(bytes);
    File(p.join(vdir, 'blobs', 'zz', 'orphan.pvb'))
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync([1]);
    final r = await v.verify();
    expect(r.checked, 3);
    expect(r.missing.single.id, a.id);
    expect(r.corrupt.single.id, b.id);
    expect(r.orphanBlobs.single, endsWith('orphan.pvb'));
    v.lock();
  });

  test('backup → restore roundtrip; tampered backup rejected', () async {
    final v = (await newVault(vdir)).vault;
    final item = await v.importBytes('x.bin', Uint8List.fromList(List.generate(200000, (i) => i % 256)));
    v.createNote(content: 'n');
    v.save();
    final bk = p.join(tmp.path, 'b.pvbackup');
    expect(await VaultBackup.create(vdir, bk), 3); // header, index, 1 blob
    v.lock();

    final restored = p.join(tmp.path, 'restored');
    await VaultBackup.restore(bk, restored);
    final r = await Vault.unlock(restored, 'correct horse');
    expect((await r.verify()).ok, isTrue);
    expect((await r.readItemBytes(r.itemById(item.id)!)).length, 200000);
    r.lock();

    final bytes = File(bk).readAsBytesSync()..[1000] ^= 1;
    File(bk).writeAsBytesSync(bytes);
    await expectLater(VaultBackup.restore(bk, p.join(tmp.path, 'r2')),
        throwsA(isA<VaultCorruptedException>()));
    expect(Directory(p.join(tmp.path, 'r2')).existsSync(), isFalse);
  });

  test('imports a CalcSafe v1 vault', () async {
    final v1 = Directory(p.join(tmp.path, 'v1'))..createSync();
    final pin = '2468';
    final rng = Random.secure();
    Uint8List rnd(int n) => Uint8List.fromList(List.generate(n, (_) => rng.nextInt(256)));
    Uint8List cbc(Uint8List key, Uint8List pt) {
      final iv = rnd(16);
      final c = pc.PaddedBlockCipherImpl(pc.PKCS7Padding(), pc.CBCBlockCipher(pc.AESEngine()))
        ..init(true, pc.PaddedBlockCipherParameters(pc.ParametersWithIV(pc.KeyParameter(key), iv), null));
      return Uint8List.fromList([...iv, ...c.process(pt)]);
    }

    final salt = rnd(16), master = rnd(32);
    final kek = VaultCrypto.sha256(Uint8List.fromList(
        [...VaultCrypto.sha256(Uint8List.fromList([...utf8.encode(pin), ...salt])), ...salt]));
    File(p.join(v1.path, 'settings.json')).writeAsStringSync(jsonEncode({
      'masterKeySalt': base64Encode(salt),
      'encryptedMasterKey': base64Encode(cbc(kek, master)),
      'passwordHash': base64Encode(VaultCrypto.sha256(
          Uint8List.fromList([...utf8.encode('verify:$pin'), ...salt]))),
    }));
    final photo = rnd(150000);
    Directory(p.join(v1.path, 'Pictures')).createSync();
    File(p.join(v1.path, 'Pictures', '1_1.enc')).writeAsBytesSync(cbc(master, photo));
    File(p.join(v1.path, 'Files', '2_2.enc'))
      ..parent.createSync()
      ..writeAsBytesSync(cbc(master, Uint8List.fromList(utf8.encode('doc'))));
    File(p.join(v1.path, 'vault_db.json')).writeAsStringSync(jsonEncode({
      'files': [
        {'originalName': 'beach.jpg', 'vaultPath': '/storage/emulated/0/x/Pictures/1_1.enc',
         'folder': 'Pictures/Trip', 'addedAt': '2025-01-01T00:00:00.000', 'isDeleted': false},
        {'originalName': 'old.txt', 'vaultPath': '/storage/emulated/0/x/Files/2_2.enc',
         'folder': 'Files', 'addedAt': '2025-01-02T00:00:00.000', 'isDeleted': true},
        {'originalName': 'gone.png', 'vaultPath': '/x/missing.enc', 'folder': 'Pictures',
         'addedAt': '2025-01-03T00:00:00.000'},
      ],
      'notes': [{'title': 'pw', 'content': 'bank 1234', 'isDeleted': false}],
      'customFolders': ['Pictures/Trip'],
    }));

    final src = CalcSafeV1Source.open(v1.path);
    expect(() => src.unlock('0000'), throwsA(isA<WrongCredentialsException>()));
    final v = (await newVault(vdir)).vault;
    final rep = await importCalcSafeV1(v, src, pin);
    expect(rep.imported, 2);
    expect(rep.notes, 1);
    expect(rep.missing, ['gone.png']);
    final beach = v.activeItems.singleWhere((i) => i.name == 'beach.jpg');
    expect(await v.readItemBytes(beach), photo);
    expect(v.folderById(beach.folderId)!.name, 'Trip');
    expect(v.trashedItems.single.name, 'old.txt');
    expect(v.index.notes.single.content, 'bank 1234');
    v.lock();
  });

  test('unlocks a CalcSafe kdfVersion 2 (Argon2id) settings file', () async {
    final v1 = Directory(p.join(tmp.path, 'v1b'))..createSync();
    final rng = Random.secure();
    Uint8List rnd(int n) => Uint8List.fromList(List.generate(n, (_) => rng.nextInt(256)));
    final salt = rnd(16), master = rnd(32), iv = rnd(16);
    final kek = VaultCrypto.argon2id(utf8.encode('135790'), salt, memoryKiB: 64, iterations: 1, parallelism: 1);
    final c = pc.PaddedBlockCipherImpl(pc.PKCS7Padding(), pc.CBCBlockCipher(pc.AESEngine()))
      ..init(true, pc.PaddedBlockCipherParameters(pc.ParametersWithIV(pc.KeyParameter(kek), iv), null));
    File(p.join(v1.path, 'settings.json')).writeAsStringSync(jsonEncode({
      'kdfVersion': 2,
      'kdfParams': {'m': 64, 't': 1, 'p': 1},
      'masterKeySalt': base64Encode(salt),
      'encryptedMasterKey': base64Encode([...iv, ...c.process(master)]),
      'masterKeyCheck': base64Encode(VaultCrypto.hmacSha256(master, utf8.encode('calcsafe-key-check'))),
    }));
    File(p.join(v1.path, 'vault_db.json')).writeAsStringSync('{}');
    final src = CalcSafeV1Source.open(v1.path);
    expect(src.unlock('135790'), master);
    expect(() => src.unlock('000000'), throwsA(isA<WrongCredentialsException>()));
  });

  test('progress callbacks may capture unsendable objects (timers, files)', () async {
    final c = await newVault(vdir);
    final src = File(p.join(tmp.path, 'a.bin'))..writeAsBytesSync(List.filled(3 << 20, 7));
    final timer = Timer(const Duration(hours: 1), () {});
    final raf = src.openSync();
    var calls = 0;
    void cb(int d, int t) {
      calls++;
      if (timer.isActive && raf.positionSync() >= 0) {}
    }
    final item = await c.vault.importFile(src.path, onProgress: cb);
    await c.vault.exportItem(item, p.join(tmp.path, 'out.bin'), onProgress: cb);
    final r = await c.vault.verify(onProgress: cb);
    expect(r.ok, isTrue);
    expect(calls, greaterThan(3));
    timer.cancel();
    raf.closeSync();
    c.vault.lock();
  });

  test('PIN slot for calculator unlock', () async {
    final c = await newVault(vdir);
    expect(Vault.hasPinSlot(vdir), isFalse);
    expect(() => c.vault.setPin('12a4'), throwsArgumentError);
    await c.vault.setPin('246810', kdf: fast);
    expect(Vault.hasPinSlot(vdir), isTrue);
    c.vault.lock();
    await expectLater(Vault.unlockWithPin(vdir, '000000'), throwsA(isA<WrongCredentialsException>()));
    final v = await Vault.unlockWithPin(vdir, '246810');
    // The PIN is not a password and vice versa.
    v.lock();
    await expectLater(Vault.unlock(vdir, '246810'), throwsA(isA<WrongCredentialsException>()));
    await expectLater(Vault.unlockWithPin(vdir, 'correct horse'), throwsA(isA<WrongCredentialsException>()));
    final v2 = await Vault.unlock(vdir, 'correct horse');
    v2.removePin();
    v2.lock();
    expect(Vault.hasPinSlot(vdir), isFalse);
    await expectLater(Vault.unlockWithPin(vdir, '246810'), throwsA(isA<WrongCredentialsException>()));
  });
}
