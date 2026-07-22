import 'dart:convert';
import 'dart:typed_data';

import 'package:calculator_vault/services/vault_key_core.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_test/flutter_test.dart';

/// Cheap Argon2id params so the state-machine tests stay fast. The real
/// defaults are exercised once in the KDF group.
const _fast = KdfParams(memoryKiB: 64, iterations: 1, parallelism: 1);

Future<Uint8List> _syncKdf(String s, Uint8List salt, KdfParams p) async =>
    deriveArgon2id(s, salt, p);

String _hex(List<int> b) =>
    b.map((e) => e.toRadixString(16).padLeft(2, '0')).join();

/// Builds settings exactly as the pre-Argon2 app wrote them (old
/// CryptoService.setupNewVault: SHA-256 derivation, `encrypt` package
/// AES-CBC, `passwordHash` verifier, plaintext recovery answer & fake PIN).
Map<String, Object?> _legacySettings(
  Uint8List masterKey,
  String pin, {
  String recoveryAnswer = '',
  String fakeVaultPin = '0000',
  bool fakeVaultEnabled = false,
}) {
  final salt = secureRandomBytes(16);
  final iv = enc.IV.fromSecureRandom(16);
  final encrypter = enc.Encrypter(
      enc.AES(enc.Key(legacyDeriveKey(pin, salt)), mode: enc.AESMode.cbc));
  final ct = encrypter.encryptBytes(masterKey, iv: iv);
  return {
    'masterKeySalt': base64Encode(salt),
    'encryptedMasterKey': base64Encode([...iv.bytes, ...ct.bytes]),
    'passwordHash': legacyHashPassword(pin, salt),
    'vaultPin': '',
    'recoveryAnswer': recoveryAnswer,
    'fakeVaultPin': fakeVaultPin,
    'fakeVaultEnabled': fakeVaultEnabled,
    'isSetupComplete': true,
  };
}

VaultKeyManager _mgr(MemoryKeyValueStore store,
        {Future<String?> Function(Uint8List, String)? legacyPinSearch}) =>
    VaultKeyManager(store,
        params: _fast, kdf: _syncKdf, legacyPinSearch: legacyPinSearch);

void main() {
  group('KDF / primitives', () {
    test('Argon2id matches the reference test vector', () {
      // phc-winner-argon2: argon2id v=19 m=2^16 t=2 p=1 "password"/"somesalt"
      final out = deriveArgon2id(
        'password',
        Uint8List.fromList(utf8.encode('somesalt')),
        const KdfParams(memoryKiB: 65536, iterations: 2, parallelism: 1),
      );
      expect(_hex(out),
          '09316115d5cf24ed5a15a31a3ba326e5cf32edc24702987c02b6566f61913cf7');
    });

    test('async (isolate) derivation equals sync derivation', () async {
      final salt = secureRandomBytes(16);
      expect(await deriveArgon2idAsync('1234', salt, _fast),
          deriveArgon2id('1234', salt, _fast));
    });

    test('KdfParams JSON round-trip and validation', () {
      expect(KdfParams.fromJson(KdfParams.defaults.toJson()),
          KdfParams.defaults);
      expect(KdfParams.fromJson({'m': 1, 't': 1, 'p': 1}), isNull);
      expect(KdfParams.fromJson('junk'), isNull);
    });

    test('aesCbc is compatible with the legacy encrypt-package format', () {
      final key = secureRandomBytes(32);
      final data = secureRandomBytes(32);
      final iv = enc.IV.fromSecureRandom(16);
      final legacy = enc.Encrypter(enc.AES(enc.Key(key), mode: enc.AESMode.cbc))
          .encryptBytes(data, iv: iv);
      expect(aesCbcDecrypt(Uint8List.fromList([...iv.bytes, ...legacy.bytes]), key),
          data);
      expect(aesCbcDecrypt(aesCbcEncrypt(data, key), key), data);
    });

    test('masterKeyCheck is HMAC-SHA256(masterKey, calcsafe-key-check)', () {
      // Known answer computed independently (Python hmac):
      // HMAC-SHA256(key = 32 x 0x00, "calcsafe-key-check")
      final mk = Uint8List(32);
      final a = computeMasterKeyCheck(mk);
      final b = computeMasterKeyCheck(Uint8List(32)..[0] = 1);
      expect(_hex(a),
          'de7c2969e3cfb753bf6a5fa559f41ce293b1e1e46fd008230f68e39e64d0b2e9');
      expect(constantTimeEquals(a, computeMasterKeyCheck(Uint8List(32))), isTrue);
      expect(constantTimeEquals(a, b), isFalse);
    });

    test('constantTimeEquals', () {
      expect(constantTimeEquals([1, 2, 3], [1, 2, 3]), isTrue);
      expect(constantTimeEquals([1, 2, 3], [1, 2, 4]), isFalse);
      expect(constantTimeEquals([1, 2], [1, 2, 3]), isFalse);
    });

    test('normalizeRecoveryAnswer trims and lowercases', () {
      expect(normalizeRecoveryAnswer('  Ha Noi \n'), 'ha noi');
    });

    test('wrap/unwrap: right secret opens, wrong secret does not', () async {
      final mk = secureRandomBytes(32);
      final check = computeMasterKeyCheck(mk);
      final slot = await wrapMasterKey(mk, '2468', _fast, kdf: _syncKdf);
      expect(await unwrapMasterKey(slot, '2468', check, kdf: _syncKdf), mk);
      for (final wrong in ['2469', '0000', '24680', '']) {
        expect(await unwrapMasterKey(slot, wrong, check, kdf: _syncKdf),
            isNull);
      }
      // Right secret but check from a different key → rejected.
      expect(
          await unwrapMasterKey(slot, '2468',
              computeMasterKeyCheck(secureRandomBytes(32)),
              kdf: _syncKdf),
          isNull);
    });

    test('legacyFindPin recovers a short legacy PIN from its verifier', () {
      final salt = secureRandomBytes(16);
      expect(legacyFindPin(salt, legacyHashPassword('0427', salt)), '0427');
      expect(legacyFindPin(salt, legacyHashPassword('7', salt)), '7');
    });
  });

  group('VaultKeyManager — new vaults', () {
    test('createVault stores no PIN verifier and unlocks with the PIN',
        () async {
      final store = MemoryKeyValueStore();
      final m = _mgr(store);
      final mk = await m.createVault('1357');

      expect(store.data['kdfVersion'], kCurrentKdfVersion);
      expect(store.data.containsKey('passwordHash'), isFalse);
      expect(store.data['masterKeyCheck'],
          base64Encode(computeMasterKeyCheck(mk)));
      expect((await m.unlock('1357'))!.masterKey, mk);
      expect(await m.unlock('1358'), isNull);
    });

    test('createVault refuses to replace an existing master key', () async {
      final m = _mgr(MemoryKeyValueStore());
      await m.createVault('1357');
      expect(() => m.createVault('2468'), throwsStateError);
    });

    test('changePin keeps the master key', () async {
      final m = _mgr(MemoryKeyValueStore());
      final mk = await m.createVault('1111');
      expect(await m.changePin('9999', '2222'), isNull);
      expect(await m.changePin('1111', '2222'), mk);
      expect(await m.unlock('1111'), isNull);
      expect((await m.unlock('2222'))!.masterKey, mk);
    });

    test('recovery: answer unwraps the same master key and re-wraps it',
        () async {
      final store = MemoryKeyValueStore();
      final m = _mgr(store);
      final mk = await m.createVault('1111');
      await m.setRecoveryAnswer(mk, '  Saigon ');
      expect(store.data.containsKey('recoveryAnswer'), isFalse);
      expect(m.hasRecovery, isTrue);

      expect(await m.unlockWithRecoveryAnswer('hanoi'), isNull);
      final recovered = await m.unlockWithRecoveryAnswer('SAIGON');
      expect(recovered, mk);

      await m.setPin(recovered!, '8642');
      expect(await m.unlock('1111'), isNull);
      expect((await m.unlock('8642'))!.masterKey, mk);
      // Recovery slot still works after the PIN reset.
      expect(await m.unlockWithRecoveryAnswer('saigon'), mk);
    });

    test('setPin / setRecoveryAnswer reject a foreign master key', () async {
      final m = _mgr(MemoryKeyValueStore());
      await m.createVault('1111');
      final other = secureRandomBytes(32);
      expect(() => m.setPin(other, '2222'), throwsStateError);
      expect(() => m.setRecoveryAnswer(other, 'x'), throwsStateError);
    });

    test('failed persistence during migration does not fail the unlock',
        () async {
      final mk = secureRandomBytes(32);
      final store = _ThrowingStore(_legacySettings(mk, '4321'));
      final res = await VaultKeyManager(store, params: _fast, kdf: _syncKdf)
          .unlock('4321');
      expect(res!.masterKey, mk);
      expect(res.migrated, isFalse);
      expect(store.data['passwordHash'], isNotNull); // legacy left intact
    });
  });

  group('VaultKeyManager — legacy migration', () {
    test('legacy unlock upgrades to Argon2id and removes passwordHash',
        () async {
      final mk = secureRandomBytes(32);
      final store = MemoryKeyValueStore(_legacySettings(mk, '4321'));
      final m = _mgr(store);
      expect(m.kdfVersion, 1);

      expect(await m.unlock('1234'), isNull);
      expect(store.data.containsKey('kdfVersion'), isFalse); // untouched

      final res = await m.unlock('4321');
      expect(res!.masterKey, mk);
      expect(res.migrated, isTrue);
      expect(store.data['kdfVersion'], 2);
      expect(store.data.containsKey('passwordHash'), isFalse);
      expect(store.data['kdfParams'], _fast.toJson());

      // Subsequent unlocks go through the new slot.
      expect((await m.unlock('4321'))!.masterKey, mk);
      expect(await m.unlock('1234'), isNull);
    });

    test('legacy plaintext recovery answer becomes a slot on unlock',
        () async {
      final mk = secureRandomBytes(32);
      final store = MemoryKeyValueStore(
          _legacySettings(mk, '4321', recoveryAnswer: 'Da Nang'));
      final m = _mgr(store);
      await m.unlock('4321');

      expect(store.data.containsKey('recoveryAnswer'), isFalse);
      expect(m.hasRecoverySlot, isTrue);
      expect(await m.unlockWithRecoveryAnswer(' da nang'), mk);
    });

    test('v2 vault with leftover plaintext answer is migrated on unlock',
        () async {
      final store = MemoryKeyValueStore();
      final m = _mgr(store);
      final mk = await m.createVault('1111');
      store.data['recoveryAnswer'] = 'Hue';
      await m.unlock('1111');
      expect(store.data.containsKey('recoveryAnswer'), isFalse);
      expect(await m.unlockWithRecoveryAnswer('hue'), mk);
    });

    test('forgotten legacy PIN: recovery keeps the original master key',
        () async {
      final mk = secureRandomBytes(32);
      final store = MemoryKeyValueStore(
          _legacySettings(mk, '0815', recoveryAnswer: 'Hue'));
      final m = _mgr(store,
          legacyPinSearch: (salt, hash) async => legacyFindPin(salt, hash));

      expect(await m.unlockWithRecoveryAnswer('wrong'), isNull);
      final recovered = await m.unlockWithRecoveryAnswer('HUE ');
      expect(recovered, mk);

      await m.setPin(recovered!, '5555');
      expect(store.data['kdfVersion'], 2);
      expect(store.data.containsKey('passwordHash'), isFalse);
      expect(store.data.containsKey('recoveryAnswer'), isFalse);
      expect((await m.unlock('5555'))!.masterKey, mk);
      expect(await m.unlockWithRecoveryAnswer('hue'), mk);
    });

    test('no recovery configured → recovery refused', () async {
      final mk = secureRandomBytes(32);
      final m = _mgr(MemoryKeyValueStore(_legacySettings(mk, '1234')));
      expect(m.hasRecovery, isFalse);
      expect(await m.unlockWithRecoveryAnswer(''), isNull);
    });
  });

  group('VaultKeyManager — fake vault PIN', () {
    test('set / verify / clear uses a salted hash', () async {
      final store = MemoryKeyValueStore();
      final m = _mgr(store);
      expect(m.hasFakePin, isFalse);
      await m.setFakePin('9090');
      expect(store.data.values.contains('9090'), isFalse);
      expect(await m.verifyFakePin('9090'), isTrue);
      expect(await m.verifyFakePin('9091'), isFalse);
      await m.setFakePin(null);
      expect(m.hasFakePin, isFalse);
      expect(await m.verifyFakePin('9090'), isFalse);
    });

    test('unused legacy default 0000 is dropped, not honoured', () async {
      final mk = secureRandomBytes(32);
      final store = MemoryKeyValueStore(_legacySettings(mk, '1234'));
      final m = _mgr(store);
      expect(m.hasFakePin, isFalse);
      expect(await m.verifyFakePin('0000'), isFalse);
      await m.migrateFakePin();
      expect(store.data.containsKey('fakeVaultPin'), isFalse);
      expect(m.hasFakePin, isFalse);
    });

    test('user-chosen legacy fake PIN is migrated to a hash', () async {
      final mk = secureRandomBytes(32);
      final store = MemoryKeyValueStore(_legacySettings(mk, '1234',
          fakeVaultPin: '0000', fakeVaultEnabled: true));
      final m = _mgr(store);
      await m.migrateFakePin();
      expect(store.data.containsKey('fakeVaultPin'), isFalse);
      expect(store.data['fakeVaultPinHash'], isA<String>());
      expect(await m.verifyFakePin('0000'), isTrue);
    });

    test('legacy fake PIN still verifies (and migrates) before migration',
        () async {
      final mk = secureRandomBytes(32);
      final store = MemoryKeyValueStore(
          _legacySettings(mk, '1234', fakeVaultPin: '5678'));
      final m = _mgr(store);
      expect(await m.verifyFakePin('5678'), isTrue);
      expect(store.data.containsKey('fakeVaultPin'), isFalse);
      expect(await m.verifyFakePin('5678'), isTrue);
    });
  });
}

/// Store whose writes always fail (simulates unwritable settings.json).
class _ThrowingStore extends MemoryKeyValueStore {
  _ThrowingStore(super.initial);
  @override
  Future<void> writeAll(Map<String, Object?> updates) async {
    throw StateError('disk full');
  }
}
