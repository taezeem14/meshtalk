import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/crypto/fake_crypto_service.dart';
import 'package:meshtalk/core/crypto/sodium_crypto_service.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sodium/sodium_sumo.dart';

class _MockSodiumSumo extends Mock implements SodiumSumo {}

class _MockCryptoSumo extends Mock implements CryptoSumo {}

class _MockSignSumo extends Mock implements SignSumo {}

class _MockBox extends Mock implements Box {}

class _MockScalarmult extends Mock implements Scalarmult {}

class _MockAead extends Mock implements Aead {}

class _MockGenericHash extends Mock implements GenericHash {}

class _MockPwhash extends Mock implements Pwhash {}

class _MockRandombytes extends Mock implements Randombytes {}

class _TrackedSecureKey implements SecureKey {
  _TrackedSecureKey(Uint8List bytes) : _bytes = Uint8List.fromList(bytes);

  final Uint8List _bytes;
  bool disposed = false;

  @override
  int get length => _bytes.length;

  @override
  Uint8List extractBytes() => Uint8List.fromList(_bytes);

  @override
  SecureKey copy() => _TrackedSecureKey(_bytes);

  @override
  T runUnlockedSync<T>(SecureCallbackFn<T> callback, {bool writable = false}) =>
      callback(_bytes);

  @override
  FutureOr<T> runUnlockedAsync<T>(
    SecureCallbackFn<FutureOr<T>> callback, {
    bool writable = false,
  }) => callback(_bytes);

  @override
  void dispose() {
    disposed = true;
    _bytes.fillRange(0, _bytes.length, 0);
  }
}

void main() {
  late _MockSodiumSumo sodium;
  late _MockCryptoSumo cryptoSumo;
  late _MockSignSumo sign;
  late _MockBox box;
  late _MockScalarmult scalarmult;
  late _MockAead aead;
  late _MockGenericHash genericHash;
  late _MockPwhash pwhash;
  late _MockRandombytes randombytes;
  late SodiumCryptoService service;
  late List<_TrackedSecureKey> allocatedKeys;
  late FakeCryptoService helper;

  setUpAll(() {
    registerFallbackValue(Uint8List(0));
    registerFallbackValue(Int8List(0));
    registerFallbackValue(_TrackedSecureKey(Uint8List(32)));
    registerFallbackValue(CryptoPwhashAlgorithm.argon2id13);
  });

  setUp(() {
    sodium = _MockSodiumSumo();
    cryptoSumo = _MockCryptoSumo();
    sign = _MockSignSumo();
    box = _MockBox();
    scalarmult = _MockScalarmult();
    aead = _MockAead();
    genericHash = _MockGenericHash();
    pwhash = _MockPwhash();
    randombytes = _MockRandombytes();
    allocatedKeys = <_TrackedSecureKey>[];
    helper = FakeCryptoService(seed: 777);

    when(() => sodium.crypto).thenReturn(cryptoSumo);
    when(() => sodium.randombytes).thenReturn(randombytes);
    when(() => cryptoSumo.sign).thenReturn(sign);
    when(() => cryptoSumo.box).thenReturn(box);
    when(() => cryptoSumo.scalarmult).thenReturn(scalarmult);
    when(() => cryptoSumo.aeadXChaCha20Poly1305IETF).thenReturn(aead);
    when(() => cryptoSumo.genericHash).thenReturn(genericHash);
    when(() => cryptoSumo.pwhash).thenReturn(pwhash);
    when(() => genericHash.keyBytesMin).thenReturn(16);
    when(() => genericHash.keyBytesMax).thenReturn(64);
    when(() => pwhash.opsLimitModerate).thenReturn(3);
    when(() => pwhash.memLimitModerate).thenReturn(268435456);
    when(() => sodium.secureCopy(any())).thenAnswer((inv) {
      final k = _TrackedSecureKey(inv.positionalArguments.first as Uint8List);
      allocatedKeys.add(k);
      return k;
    });

    service = SodiumCryptoService(sodium);
  });

  group('SodiumCryptoService (unit + zeroization + error paths)', () {
    test(
      'generateIdentity generates both pairs and disposes SecureKeys',
      () async {
        final edSec = _TrackedSecureKey(Uint8List(64)..fillRange(0, 64, 1));
        final xSec = _TrackedSecureKey(Uint8List(32)..fillRange(0, 32, 2));
        when(() => sign.keyPair()).thenReturn(
          KeyPair(publicKey: Uint8List(32), secretKey: edSec),
        );
        when(() => box.keyPair()).thenReturn(
          KeyPair(publicKey: Uint8List(32), secretKey: xSec),
        );

        final res = await service.generateIdentity();
        expect(res.isOk, isTrue);
        expect(edSec.disposed, isTrue);
        expect(xSec.disposed, isTrue);

        when(() => sign.keyPair()).thenThrow(SodiumException());
        expect((await service.generateSigningKeyPair()).isErr, isTrue);

        when(() => box.keyPair()).thenThrow(SodiumException());
        expect((await service.generateEncryptionKeyPair()).isErr, isTrue);
      },
    );

    test('randomBytes and blake2b256 delegate and dispose keys', () {
      expect(service.randomBytes(0), isEmpty);
      expect(() => service.randomBytes(-1), throwsArgumentError);

      when(() => randombytes.buf(16)).thenReturn(Uint8List(16));
      expect(service.randomBytes(16), hasLength(16));

      when(
        () => genericHash(
          message: any(named: 'message'),
          outLen: 32,
          key: any(named: 'key'),
        ),
      ).thenAnswer(
        (inv) => helper.blake2b256(
          inv.namedArguments[#message] as Uint8List,
          key: (inv.namedArguments[#key] as SecureKey?)?.extractBytes(),
        ),
      );

      final d1 = service.blake2b256(Uint8List.fromList(<int>[1, 2, 3]));
      expect(d1, hasLength(32));

      final d2 = service.blake2b256(
        Uint8List.fromList(<int>[1, 2, 3]),
        key: Uint8List(32),
      );
      expect(d2, hasLength(32));
      expect(allocatedKeys.every((k) => k.disposed), isTrue);

      expect(
        () => service.blake2b256(Uint8List(4), key: Uint8List(4)),
        throwsArgumentError,
      );
    });

    test(
      'deriveSharedKey validates lengths, rejects all-zero point, and disposes',
      () async {
        expect(
          (await service.deriveSharedKey(
            localPrivateKey: Uint8List(10),
            remotePublicKey: Uint8List(32),
          )).isErr,
          isTrue,
        );
        expect(
          (await service.deriveSharedKey(
            localPrivateKey: Uint8List(32),
            remotePublicKey: Uint8List(10),
          )).isErr,
          isTrue,
        );

        // All-zero shared secret MUST be rejected.
        final zeroOut = _TrackedSecureKey(Uint8List(32));
        when(
          () => scalarmult(
            n: any(named: 'n'),
            p: any(named: 'p'),
          ),
        ).thenReturn(zeroOut);
        final zeroRes = await service.deriveSharedKey(
          localPrivateKey: Uint8List(32),
          remotePublicKey: Uint8List(32),
        );
        expect(zeroRes.isErr, isTrue);
        expect(zeroRes.failureOrNull!.code, 'LOW_ORDER_POINT');
        expect(zeroOut.disposed, isTrue);
        expect(allocatedKeys.every((k) => k.disposed), isTrue);

        // Non-zero valid output succeeds.
        final goodOut = _TrackedSecureKey(Uint8List(32)..[0] = 9);
        when(
          () => scalarmult(
            n: any(named: 'n'),
            p: any(named: 'p'),
          ),
        ).thenReturn(goodOut);
        final okRes = await service.deriveSharedKey(
          localPrivateKey: Uint8List(32),
          remotePublicKey: Uint8List(32),
        );
        expect(okRes.isOk, isTrue);
        expect(goodOut.disposed, isTrue);

        // SodiumException mapped to CryptoFailure.
        when(
          () => scalarmult(
            n: any(named: 'n'),
            p: any(named: 'p'),
          ),
        ).thenThrow(SodiumException());
        expect(
          (await service.deriveSharedKey(
            localPrivateKey: Uint8List(32),
            remotePublicKey: Uint8List(32),
          )).isErr,
          isTrue,
        );
      },
    );

    test(
      'aeadEncrypt and aeadDecrypt validate sizes, map auth failures, and dispose',
      () async {
        expect(
          (await service.aeadEncrypt(
            key: Uint8List(16),
            nonce: Uint8List(24),
            plaintext: Uint8List(4),
            associatedData: Uint8List(0),
          )).isErr,
          isTrue,
        );
        expect(
          (await service.aeadEncrypt(
            key: Uint8List(32),
            nonce: Uint8List(12),
            plaintext: Uint8List(4),
            associatedData: Uint8List(0),
          )).isErr,
          isTrue,
        );

        when(
          () => aead.encrypt(
            message: any(named: 'message'),
            nonce: any(named: 'nonce'),
            key: any(named: 'key'),
            additionalData: any(named: 'additionalData'),
          ),
        ).thenReturn(Uint8List(20));

        final enc = await service.aeadEncrypt(
          key: Uint8List(32),
          nonce: Uint8List(24),
          plaintext: Uint8List(4),
          associatedData: Uint8List(8),
        );
        expect(enc.isOk, isTrue);
        expect(allocatedKeys.every((k) => k.disposed), isTrue);

        when(
          () => aead.decrypt(
            cipherText: any(named: 'cipherText'),
            nonce: any(named: 'nonce'),
            key: any(named: 'key'),
            additionalData: any(named: 'additionalData'),
          ),
        ).thenReturn(Uint8List(4));
        final dec = await service.aeadDecrypt(
          key: Uint8List(32),
          nonce: Uint8List(24),
          ciphertext: Uint8List(20),
          associatedData: Uint8List(8),
        );
        expect(dec.isOk, isTrue);

        // Short ciphertext rejected before FFI call.
        expect(
          (await service.aeadDecrypt(
            key: Uint8List(32),
            nonce: Uint8List(24),
            ciphertext: Uint8List(10),
            associatedData: Uint8List(0),
          )).isErr,
          isTrue,
        );

        // Auth tag mismatch mapped cleanly.
        when(
          () => aead.decrypt(
            cipherText: any(named: 'cipherText'),
            nonce: any(named: 'nonce'),
            key: any(named: 'key'),
            additionalData: any(named: 'additionalData'),
          ),
        ).thenThrow(SodiumException());
        final failDec = await service.aeadDecrypt(
          key: Uint8List(32),
          nonce: Uint8List(24),
          ciphertext: Uint8List(20),
          associatedData: Uint8List(8),
        );
        expect(failDec.failureOrNull!.code, 'AEAD_AUTH_FAILED');
        expect(allocatedKeys.every((k) => k.disposed), isTrue);
      },
    );

    test(
      'sign, verify, and deriveKeyFromPassphrase enforce bounds and dispose',
      () async {
        expect(
          (await service.sign(
            message: Uint8List(4),
            privateKey: Uint8List(32),
          )).isErr,
          isTrue,
        );
        when(
          () => sign.detached(
            message: any(named: 'message'),
            secretKey: any(named: 'secretKey'),
          ),
        ).thenReturn(Uint8List(64));
        expect(
          (await service.sign(
            message: Uint8List(4),
            privateKey: Uint8List(64),
          )).isOk,
          isTrue,
        );

        expect(
          (await service.verify(
            message: Uint8List(4),
            signature: Uint8List(10),
            publicKey: Uint8List(32),
          )).isErr,
          isTrue,
        );
        expect(
          (await service.verify(
            message: Uint8List(4),
            signature: Uint8List(64),
            publicKey: Uint8List(10),
          )).isErr,
          isTrue,
        );
        when(
          () => sign.verifyDetached(
            signature: any(named: 'signature'),
            message: any(named: 'message'),
            publicKey: any(named: 'publicKey'),
          ),
        ).thenReturn(true);
        expect(
          (await service.verify(
            message: Uint8List(4),
            signature: Uint8List(64),
            publicKey: Uint8List(32),
          )).valueOrNull,
          isTrue,
        );

        // Argon2id
        expect(
          (await service.deriveKeyFromPassphrase(
            passphrase: '',
            salt: Uint8List(16),
          )).isErr,
          isTrue,
        );
        expect(
          (await service.deriveKeyFromPassphrase(
            passphrase: 'secretpass',
            salt: Uint8List(8),
          )).isErr,
          isTrue,
        );
        final derived = _TrackedSecureKey(Uint8List(32)..[0] = 7);
        when(
          () => pwhash(
            outLen: 32,
            password: any(named: 'password'),
            salt: any(named: 'salt'),
            opsLimit: any(named: 'opsLimit'),
            memLimit: any(named: 'memLimit'),
            alg: CryptoPwhashAlgorithm.argon2id13,
          ),
        ).thenReturn(derived);
        final pwRes = await service.deriveKeyFromPassphrase(
          passphrase: 'strong-passphrase',
          salt: Uint8List(16),
        );
        expect(pwRes.isOk, isTrue);
        expect(derived.disposed, isTrue);
      },
    );

    test(
      'computeRecipientTag and computeSafetyNumber match spec and are symmetric',
      () {
        when(
          () => genericHash(
            message: any(named: 'message'),
            outLen: 32,
            key: any(named: 'key'),
          ),
        ).thenAnswer(
          (inv) => helper.blake2b256(inv.namedArguments[#message] as Uint8List),
        );

        final pubA = Uint8List.fromList(List<int>.generate(32, (i) => i + 1));
        final pubB = Uint8List.fromList(List<int>.generate(32, (i) => 200 - i));

        final tagDay1 = service.computeRecipientTag(
          recipientX25519PublicKey: pubA,
          dayNumber: 20500,
        );
        final tagDay2 = service.computeRecipientTag(
          recipientX25519PublicKey: pubA,
          dayNumber: 20501,
        );
        expect(tagDay1, hasLength(8));
        expect(tagDay1, isNot(tagDay2));

        final snAB = service.computeSafetyNumber(
          localIdentityKey: pubA,
          remoteIdentityKey: pubB,
        );
        final snBA = service.computeSafetyNumber(
          localIdentityKey: pubB,
          remoteIdentityKey: pubA,
        );
        expect(snAB, snBA);
        expect(snAB.split(' '), hasLength(12));
        expect(RegExp(r'^(\d{5} ){11}\d{5}$').hasMatch(snAB), isTrue);

        expect(
          () => service.computeRecipientTag(
            recipientX25519PublicKey: Uint8List(10),
            dayNumber: 1,
          ),
          throwsArgumentError,
        );
        expect(
          () => service.computeRecipientTag(
            recipientX25519PublicKey: pubA,
            dayNumber: -1,
          ),
          throwsArgumentError,
        );
        expect(
          () => service.computeSafetyNumber(
            localIdentityKey: Uint8List(10),
            remoteIdentityKey: pubB,
          ),
          throwsArgumentError,
        );
      },
    );
  });
}
