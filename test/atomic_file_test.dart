import 'dart:convert';
import 'dart:io';

import 'package:calculator_vault/services/atomic_file.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  late String path;

  Map<String, dynamic> parse(String s) =>
      Map<String, dynamic>.from(jsonDecode(s) as Map);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('atomic_file_test');
    path = '${dir.path}/vault_db.json';
  });
  tearDown(() => dir.delete(recursive: true));

  test('no file at all → null (fresh install)', () async {
    expect(await AtomicFile.read(path, parse), isNull);
  });

  test('write keeps previous version as .bak and leaves no .tmp', () async {
    await AtomicFile.writeString(path, '{"v":1}');
    await AtomicFile.writeString(path, '{"v":2}');
    expect(parse(await File(path).readAsString())['v'], 2);
    expect(parse(await File('$path.bak').readAsString())['v'], 1);
    expect(File('$path.tmp').existsSync(), isFalse);
    expect((await AtomicFile.read(path, parse))!['v'], 2);
  });

  test('corrupt main file falls back to .bak', () async {
    await AtomicFile.writeString(path, '{"v":1}');
    await AtomicFile.writeString(path, '{"v":2}');
    await File(path).writeAsString('{"v":'); // torn write
    expect((await AtomicFile.read(path, parse))!['v'], 1);
  });

  test('empty main file falls back to .bak', () async {
    await AtomicFile.writeString(path, '{"v":1}');
    await AtomicFile.writeString(path, '{"v":2}');
    await File(path).writeAsString('');
    expect((await AtomicFile.read(path, parse))!['v'], 1);
  });

  test('missing main (crash between renames) falls back to .bak', () async {
    await AtomicFile.writeString(path, '{"v":1}');
    await AtomicFile.writeString(path, '{"v":2}');
    await File(path).delete();
    expect((await AtomicFile.read(path, parse))!['v'], 1);
  });

  test('main and backup both unreadable → throws, never empty data',
      () async {
    await File(path).writeAsString('garbage');
    await File('$path.bak').writeAsString('');
    expect(() => AtomicFile.read(path, parse),
        throwsA(isA<PersistedDataUnreadableException>()));
  });

  test('concurrent writes are serialized; last one wins', () async {
    await Future.wait([
      for (var i = 0; i < 20; i++) AtomicFile.writeString(path, '{"v":$i}'),
    ]);
    expect((await AtomicFile.read(path, parse))!['v'], 19);
  });
}
