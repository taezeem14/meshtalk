import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/crypto/crypto_service.dart';
import 'package:meshtalk/core/crypto/fake_crypto_service.dart';
import 'package:meshtalk/core/utils/result.dart';
import 'package:meshtalk/data/security/secure_key_store.dart';
import 'package:mocktail/mocktail.dart';

final class MockFlutterSecureStorage extends Mock
    implements FlutterSecureStorage {}

void main() {
  late FakeCryptoService crypto;
  late IdentityKeyBundle sampleIdentity;

  setUp(() async {
    crypto = FakeCryptoService(seed: 0x5EC0E701);
    sampleIdentity = (await crypto.generateIdentity()).valueOrNull!;
  });

  group('InMemorySecureKeyStore', () {
    late InMemorySecureKeyStore store;

    setUp(() {
      store = InMemorySecureKeyStore();
    });

    test('loadIdentity returns Ok(null) when store is empty', () async {
      final result = await store.loadIdentity();
      expect(result.isOk, isTrue);
      expect(result.valueOrNull, isNull);
    });

    test('saveIdentity and loadIdentity round-trip accurately', () async {
      final saveResult = await store.saveIdentity(sampleIdentity);
      expect(saveResult.isOk, isTrue);

      final loadResult = await store.loadIdentity();
      expect(loadResult.isOk, isTrue);
      expect(loadResult.valueOrNull, sampleIdentity);
    });

    test('rejects corrupt key lengths on read', () async {
      await store.saveIdentity(sampleIdentity);

      // Corrupt Ed25519 private key length (32 bytes instead of 64).
      store.setRawEntryForTesting(
        SecureKeyStoreKeys.ed25519Private,
        base64Encode(Uint8List(32)),
      );

      final loadResult = await store.loadIdentity();
      expect(loadResult.isErr, isTrue);
      expect(loadResult.failureOrNull, isA<StorageFailure>());
      expect(loadResult.failureOrNull?.code, 'CORRUPT_KEY_LENGTH');
    });

    test('rejects invalid Base64 encoding on read', () async {
      await store.saveIdentity(sampleIdentity);
      store.setRawEntryForTesting(
        SecureKeyStoreKeys.x25519Public,
        '!!!not-valid-base64!!!',
      );

      final loadResult = await store.loadIdentity();
      expect(loadResult.isErr, isTrue);
      expect(loadResult.failureOrNull?.code, 'CORRUPT_KEY_ENCODING');
    });

    test('rejects incomplete identity store on read', () async {
      store.setRawEntryForTesting(
        SecureKeyStoreKeys.ed25519Public,
        base64Encode(sampleIdentity.signing.publicKey),
      );

      final loadResult = await store.loadIdentity();
      expect(loadResult.isErr, isTrue);
      expect(loadResult.failureOrNull?.code, 'INCOMPLETE_IDENTITY_STORE');
    });

    test('rejects invalid key lengths on saveIdentity', () async {
      final invalidBundle = IdentityKeyBundle(
        signing: KeyPairBytes(
          publicKey: Uint8List(16),
          privateKey: sampleIdentity.signing.privateKey,
        ),
        encryption: sampleIdentity.encryption,
      );

      final result = await store.saveIdentity(invalidBundle);
      expect(result.isErr, isTrue);
      expect(result.failureOrNull?.code, 'INVALID_KEY_LENGTH');
    });

    test('loadOrCreateIdentity creates once and reuses thereafter', () async {
      final first = await store.loadOrCreateIdentity(crypto);
      expect(first.isOk, isTrue);

      final second = await store.loadOrCreateIdentity(crypto);
      expect(second.isOk, isTrue);
      expect(second.valueOrNull, first.valueOrNull);
    });

    test(
      'loadOrCreateIdentity fails without overwriting corrupt identity',
      () async {
        store
          ..setRawEntryForTesting(
            SecureKeyStoreKeys.ed25519Public,
            base64Encode(Uint8List(12)),
          )
          ..setRawEntryForTesting(
            SecureKeyStoreKeys.ed25519Private,
            base64Encode(sampleIdentity.signing.privateKey),
          )
          ..setRawEntryForTesting(
            SecureKeyStoreKeys.x25519Public,
            base64Encode(sampleIdentity.encryption.publicKey),
          )
          ..setRawEntryForTesting(
            SecureKeyStoreKeys.x25519Private,
            base64Encode(sampleIdentity.encryption.privateKey),
          );

        final result = await store.loadOrCreateIdentity(crypto);
        expect(result.isErr, isTrue);
        expect(result.failureOrNull?.code, 'CORRUPT_KEY_LENGTH');
      },
    );

    test('readSecret, writeSecret, and deleteAllKeys manage secrets', () async {
      expect((await store.readSecret('sqlcipher_key')).valueOrNull, isNull);
      expect((await store.readSecret('   ')).isErr, isTrue);
      expect((await store.writeSecret('', 'abc')).isErr, isTrue);

      await store.saveIdentity(sampleIdentity);
      final writeResult = await store.writeSecret('sqlcipher_key', 's3cr3t');
      expect(writeResult.isOk, isTrue);
      expect((await store.readSecret('sqlcipher_key')).valueOrNull, 's3cr3t');

      // Add an unrelated non-MeshTalk key to verify namespace scoping.
      store.setRawEntryForTesting('other.app.key', 'keep-me');

      final deleteResult = await store.deleteAllKeys();
      expect(deleteResult.isOk, isTrue);

      expect((await store.loadIdentity()).valueOrNull, isNull);
      expect((await store.readSecret('sqlcipher_key')).valueOrNull, isNull);
      expect(store.rawEntries['other.app.key'], 'keep-me');
    });
  });

  group('FlutterSecureKeyStore (mocktail)', () {
    late MockFlutterSecureStorage mockStorage;
    late FlutterSecureKeyStore store;
    late Map<String, String> backingMap;

    setUp(() {
      mockStorage = MockFlutterSecureStorage();
      store = FlutterSecureKeyStore(storage: mockStorage);
      backingMap = <String, String>{};

      when(() => mockStorage.read(key: any(named: 'key'))).thenAnswer((
        invocation,
      ) async {
        final key = invocation.namedArguments[#key] as String;
        return backingMap[key];
      });

      when(
        () => mockStorage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        ),
      ).thenAnswer((invocation) async {
        final key = invocation.namedArguments[#key] as String;
        final value = invocation.namedArguments[#value] as String?;
        if (value == null) {
          backingMap.remove(key);
        } else {
          backingMap[key] = value;
        }
      });

      when(() => mockStorage.delete(key: any(named: 'key'))).thenAnswer((
        invocation,
      ) async {
        final key = invocation.namedArguments[#key] as String;
        backingMap.remove(key);
      });

      when(
        () => mockStorage.readAll(),
      ).thenAnswer((_) async => Map<String, String>.from(backingMap));
    });

    test(
      'saves under exact meshtalk.v1 namespaced keys and loads back',
      () async {
        final saveResult = await store.saveIdentity(sampleIdentity);
        expect(saveResult.isOk, isTrue);

        verify(
          () => mockStorage.write(
            key: 'meshtalk.v1.ed25519.pub',
            value: base64Encode(sampleIdentity.signing.publicKey),
          ),
        ).called(1);
        verify(
          () => mockStorage.write(
            key: 'meshtalk.v1.ed25519.sec',
            value: base64Encode(sampleIdentity.signing.privateKey),
          ),
        ).called(1);
        verify(
          () => mockStorage.write(
            key: 'meshtalk.v1.x25519.pub',
            value: base64Encode(sampleIdentity.encryption.publicKey),
          ),
        ).called(1);
        verify(
          () => mockStorage.write(
            key: 'meshtalk.v1.x25519.sec',
            value: base64Encode(sampleIdentity.encryption.privateKey),
          ),
        ).called(1);

        final loadResult = await store.loadIdentity();
        expect(loadResult.isOk, isTrue);
        expect(loadResult.valueOrNull, sampleIdentity);
      },
    );

    test('rejects corrupt key length read from FlutterSecureStorage', () async {
      await store.saveIdentity(sampleIdentity);
      backingMap[SecureKeyStoreKeys.x25519Private] = base64Encode(
        Uint8List(15),
      );

      final loadResult = await store.loadIdentity();
      expect(loadResult.isErr, isTrue);
      expect(loadResult.failureOrNull, isA<StorageFailure>());
      expect(loadResult.failureOrNull?.code, 'CORRUPT_KEY_LENGTH');
    });

    test('loadOrCreateIdentity generates, persists, and reloads', () async {
      final created = await store.loadOrCreateIdentity(crypto);
      expect(created.isOk, isTrue);

      final reloaded = await store.loadOrCreateIdentity(crypto);
      expect(reloaded.isOk, isTrue);
      expect(reloaded.valueOrNull, created.valueOrNull);
    });

    test('deleteAllKeys wipes all MeshTalk keys and custom secrets', () async {
      await store.saveIdentity(sampleIdentity);
      await store.writeSecret('db_key', 'top-secret-db-key');
      backingMap['unrelated.plugin.key'] = 'preserve';

      final deleteResult = await store.deleteAllKeys();
      expect(deleteResult.isOk, isTrue);

      expect(backingMap.containsKey('meshtalk.v1.ed25519.pub'), isFalse);
      expect(backingMap.containsKey('meshtalk.v1.ed25519.sec'), isFalse);
      expect(backingMap.containsKey('meshtalk.v1.x25519.pub'), isFalse);
      expect(backingMap.containsKey('meshtalk.v1.x25519.sec'), isFalse);
      expect(
        backingMap.containsKey('${SecureKeyStoreKeys.secretPrefix}db_key'),
        isFalse,
      );
      expect(backingMap['unrelated.plugin.key'], 'preserve');
    });

    test('wraps storage exceptions into StorageFailure cleanly', () async {
      when(
        () => mockStorage.read(key: any(named: 'key')),
      ).thenThrow(Exception('Keystore locked'));

      final loadResult = await store.loadIdentity();
      expect(loadResult.isErr, isTrue);
      expect(loadResult.failureOrNull?.code, 'SECURE_STORAGE_READ_FAILED');

      final secretRead = await store.readSecret('db_key');
      expect(secretRead.isErr, isTrue);
      expect(secretRead.failureOrNull?.code, 'SECURE_STORAGE_READ_FAILED');

      when(
        () => mockStorage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        ),
      ).thenThrow(Exception('Keystore write error'));

      final saveResult = await store.saveIdentity(sampleIdentity);
      expect(saveResult.isErr, isTrue);
      expect(saveResult.failureOrNull?.code, 'SECURE_STORAGE_WRITE_FAILED');

      when(
        () => mockStorage.delete(key: any(named: 'key')),
      ).thenThrow(Exception('Keystore delete error'));

      final deleteResult = await store.deleteAllKeys();
      expect(deleteResult.isErr, isTrue);
      expect(deleteResult.failureOrNull?.code, 'SECURE_STORAGE_DELETE_FAILED');
    });
  });
}
