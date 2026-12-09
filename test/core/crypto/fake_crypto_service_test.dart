import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/crypto/crypto_service.dart';
import 'package:meshtalk/core/crypto/fake_crypto_service.dart';
import 'package:meshtalk/core/models/envelope.dart';
import 'package:meshtalk/core/models/inner_plaintext.dart';
import 'package:meshtalk/core/protocol/envelope_codec.dart';
import 'package:meshtalk/core/protocol/inner_plaintext_codec.dart';
import 'package:meshtalk/core/protocol/protocol_constants.dart';

void main() {
  group('FakeCryptoService', () {
    test(
      'produces exact libsodium primitive byte lengths and deterministic outputs',
      () async {
        final a = FakeCryptoService(seed: 12345);
        final b = FakeCryptoService(seed: 12345);

        final idA = (await a.generateIdentity()).valueOrNull!;
        final idB = (await b.generateIdentity()).valueOrNull!;

        expect(idA, idB);
        expect(
          idA.signing.publicKey.length,
          CryptoConstants.ed25519PublicKeyBytes,
        );
        expect(
          idA.signing.privateKey.length,
          CryptoConstants.ed25519PrivateKeyBytes,
        );
        expect(idA.encryption.publicKey.length, CryptoConstants.x25519KeyBytes);
        expect(
          idA.encryption.privateKey.length,
          CryptoConstants.x25519KeyBytes,
        );

        final nonce = a.randomBytes(CryptoConstants.xChaCha20NonceBytes);
        expect(nonce.length, 24);
        expect(a.blake2b256(Uint8List.fromList(<int>[1, 2, 3])).length, 32);
      },
    );

    test(
      'deriveSharedKey is symmetric across Alice and Bob (even across instances)',
      () async {
        final aliceCrypto = FakeCryptoService(seed: 1);
        final bobCrypto = FakeCryptoService(seed: 2);
        final carolCrypto = FakeCryptoService(seed: 3);

        final alice =
            (await aliceCrypto.generateEncryptionKeyPair()).valueOrNull!;
        final bob = (await bobCrypto.generateEncryptionKeyPair()).valueOrNull!;
        final carol =
            (await carolCrypto.generateEncryptionKeyPair()).valueOrNull!;

        final ab = (await aliceCrypto.deriveSharedKey(
          localPrivateKey: alice.privateKey,
          remotePublicKey: bob.publicKey,
        )).valueOrNull!;
        final ba = (await bobCrypto.deriveSharedKey(
          localPrivateKey: bob.privateKey,
          remotePublicKey: alice.publicKey,
        )).valueOrNull!;
        final ac = (await aliceCrypto.deriveSharedKey(
          localPrivateKey: alice.privateKey,
          remotePublicKey: carol.publicKey,
        )).valueOrNull!;

        expect(ab.length, 32);
        expect(ab, ba);
        expect(ab, isNot(ac));

        // Rejects all-zero keys and wrong key lengths.
        expect(
          (await aliceCrypto.deriveSharedKey(
            localPrivateKey: Uint8List(32),
            remotePublicKey: bob.publicKey,
          )).isErr,
          isTrue,
        );
        expect(
          (await aliceCrypto.deriveSharedKey(
            localPrivateKey: alice.privateKey,
            remotePublicKey: Uint8List(31),
          )).isErr,
          isTrue,
        );
      },
    );

    test(
      'AEAD round-trips and fails on any bit flip in ciphertext, tag, AAD, nonce, or key',
      () async {
        final crypto = FakeCryptoService(seed: 77);
        final key = crypto.randomBytes(32);
        final nonce = crypto.randomBytes(24);
        final aad = crypto.randomBytes(25);
        final plaintext = Uint8List.fromList(
          utf8.encode('MeshTalk E2EE payload'),
        );

        final encrypted = (await crypto.aeadEncrypt(
          key: key,
          nonce: nonce,
          plaintext: plaintext,
          associatedData: aad,
        )).valueOrNull!;

        expect(encrypted.ciphertext.length, plaintext.length + 16);
        expect(
          encrypted.ciphertext.sublist(0, plaintext.length),
          isNot(plaintext),
        );

        final decrypted = (await crypto.aeadDecrypt(
          key: key,
          nonce: nonce,
          ciphertext: encrypted.ciphertext,
          associatedData: aad,
        )).valueOrNull!;
        expect(decrypted, plaintext);

        // Flip 1 bit in ciphertext body.
        final flippedBody = Uint8List.fromList(encrypted.ciphertext)
          ..[0] ^= 0x01;
        expect(
          (await crypto.aeadDecrypt(
            key: key,
            nonce: nonce,
            ciphertext: flippedBody,
            associatedData: aad,
          )).failureOrNull?.code,
          'AEAD_AUTH_FAILED',
        );

        // Flip 1 bit in authentication tag.
        final flippedTag = Uint8List.fromList(encrypted.ciphertext)
          ..[encrypted.ciphertext.length - 1] ^= 0x80;
        expect(
          (await crypto.aeadDecrypt(
            key: key,
            nonce: nonce,
            ciphertext: flippedTag,
            associatedData: aad,
          )).failureOrNull?.code,
          'AEAD_AUTH_FAILED',
        );

        // Flip 1 bit in AAD.
        final flippedAad = Uint8List.fromList(aad)..[12] ^= 0x04;
        expect(
          (await crypto.aeadDecrypt(
            key: key,
            nonce: nonce,
            ciphertext: encrypted.ciphertext,
            associatedData: flippedAad,
          )).failureOrNull?.code,
          'AEAD_AUTH_FAILED',
        );

        // Flip 1 bit in nonce.
        final flippedNonce = Uint8List.fromList(nonce)..[5] ^= 0x10;
        expect(
          (await crypto.aeadDecrypt(
            key: key,
            nonce: flippedNonce,
            ciphertext: encrypted.ciphertext,
            associatedData: aad,
          )).failureOrNull?.code,
          'AEAD_AUTH_FAILED',
        );

        // Flip 1 bit in key.
        final flippedKey = Uint8List.fromList(key)..[31] ^= 0x02;
        expect(
          (await crypto.aeadDecrypt(
            key: flippedKey,
            nonce: nonce,
            ciphertext: encrypted.ciphertext,
            associatedData: aad,
          )).failureOrNull?.code,
          'AEAD_AUTH_FAILED',
        );
      },
    );

    test(
      'sign and verify are deterministic and reject tampered message, signature, or wrong key',
      () async {
        final crypto = FakeCryptoService(seed: 101);
        final alice = (await crypto.generateSigningKeyPair()).valueOrNull!;
        final bob = (await crypto.generateSigningKeyPair()).valueOrNull!;
        final message = Uint8List.fromList(utf8.encode('signed transcript'));

        final sig1 = (await crypto.sign(
          message: message,
          privateKey: alice.privateKey,
        )).valueOrNull!;
        final sig2 = (await crypto.sign(
          message: message,
          privateKey: alice.privateKey,
        )).valueOrNull!;

        expect(sig1.length, 64);
        expect(sig1, sig2);

        // Valid verification (even from a separate FakeCryptoService instance).
        final verifier = FakeCryptoService(seed: 999);
        expect(
          (await verifier.verify(
            message: message,
            signature: sig1,
            publicKey: alice.publicKey,
          )).valueOrNull,
          isTrue,
        );

        // Tampered message.
        final tamperedMsg = Uint8List.fromList(message)..[0] ^= 0x01;
        expect(
          (await verifier.verify(
            message: tamperedMsg,
            signature: sig1,
            publicKey: alice.publicKey,
          )).valueOrNull,
          isFalse,
        );

        // Tampered signature.
        final tamperedSig = Uint8List.fromList(sig1)..[63] ^= 0x01;
        expect(
          (await verifier.verify(
            message: message,
            signature: tamperedSig,
            publicKey: alice.publicKey,
          )).valueOrNull,
          isFalse,
        );

        // Wrong public key.
        expect(
          (await verifier.verify(
            message: message,
            signature: sig1,
            publicKey: bob.publicKey,
          )).valueOrNull,
          isFalse,
        );

        // Corrupted private key rejected on sign.
        final badPriv = Uint8List.fromList(alice.privateKey)..[0] ^= 0xFF;
        expect(
          (await crypto.sign(message: message, privateKey: badPriv)).isErr,
          isTrue,
        );
      },
    );

    test(
      'computeRecipientTag rotates daily and matches domain-separated blake2b256',
      () async {
        final crypto = FakeCryptoService(seed: 55);
        final bob = (await crypto.generateEncryptionKeyPair()).valueOrNull!;

        final tagDay1 = crypto.computeRecipientTag(
          recipientX25519PublicKey: bob.publicKey,
          dayNumber: 20000,
        );
        final tagDay2 = crypto.computeRecipientTag(
          recipientX25519PublicKey: bob.publicKey,
          dayNumber: 20001,
        );

        expect(tagDay1.length, 8);
        expect(tagDay2.length, 8);
        expect(tagDay1, isNot(tagDay2));

        // Verify exact construction: blake2b256("meshtalk-v1-rtag" || pub || uint64_be(day))[0..8].
        final dayBytes = Uint8List(8);
        ByteData.sublistView(dayBytes).setUint64(0, 20000);
        final expectedInput = Uint8List.fromList(<int>[
          ...ProtocolConstants.domainRecipientTag,
          ...bob.publicKey,
          ...dayBytes,
        ]);
        expect(tagDay1, crypto.blake2b256(expectedInput).sublist(0, 8));
      },
    );

    test(
      'computeSafetyNumber is symmetric and formatted as 12 5-digit blocks',
      () async {
        final crypto = FakeCryptoService(seed: 88);
        final alice = (await crypto.generateSigningKeyPair()).valueOrNull!;
        final bob = (await crypto.generateSigningKeyPair()).valueOrNull!;
        final carol = (await crypto.generateSigningKeyPair()).valueOrNull!;

        final snAB = crypto.computeSafetyNumber(
          localIdentityKey: alice.publicKey,
          remoteIdentityKey: bob.publicKey,
        );
        final snBA = crypto.computeSafetyNumber(
          localIdentityKey: bob.publicKey,
          remoteIdentityKey: alice.publicKey,
        );
        final snAC = crypto.computeSafetyNumber(
          localIdentityKey: alice.publicKey,
          remoteIdentityKey: carol.publicKey,
        );

        expect(snAB, snBA);
        expect(snAB, isNot(snAC));
        expect(RegExp(r'^\d{5}( \d{5}){11}$').hasMatch(snAB), isTrue);
      },
    );

    test(
      'deriveKeyFromPassphrase is deterministic and rejects invalid inputs',
      () async {
        final crypto = FakeCryptoService(seed: 66);
        final salt1 = crypto.randomBytes(16);
        final salt2 = crypto.randomBytes(16);

        final k1 = (await crypto.deriveKeyFromPassphrase(
          passphrase: 'correct-horse-battery-staple',
          salt: salt1,
        )).valueOrNull!;
        final k1Again = (await crypto.deriveKeyFromPassphrase(
          passphrase: 'correct-horse-battery-staple',
          salt: salt1,
        )).valueOrNull!;
        final kDifferentSalt = (await crypto.deriveKeyFromPassphrase(
          passphrase: 'correct-horse-battery-staple',
          salt: salt2,
        )).valueOrNull!;

        expect(k1.length, 32);
        expect(k1, k1Again);
        expect(k1, isNot(kDifferentSalt));

        expect(
          (await crypto.deriveKeyFromPassphrase(
            passphrase: '',
            salt: salt1,
          )).isErr,
          isTrue,
        );
        expect(
          (await crypto.deriveKeyFromPassphrase(
            passphrase: 'ok',
            salt: Uint8List(8),
          )).isErr,
          isTrue,
        );
      },
    );

    test(
      'end-to-end sealed envelope encrypt -> relay -> decrypt -> verify',
      () async {
        final aliceCrypto = FakeCryptoService(seed: 10);
        final bobCrypto = FakeCryptoService(seed: 20);
        final carolCrypto = FakeCryptoService(seed: 30);

        final alice = (await aliceCrypto.generateIdentity()).valueOrNull!;
        final bob = (await bobCrypto.generateIdentity()).valueOrNull!;
        final carol = (await carolCrypto.generateIdentity()).valueOrNull!;

        const createdAt = 1700000000000;
        const expiresAt = createdAt + ProtocolConstants.defaultTtlMs;
        const dayNumber = (createdAt ~/ 1000) ~/ 86400;

        final unsignedInner = InnerPlaintext(
          messageType: InnerMessageType.textMessage,
          senderEd25519PublicKey: alice.signing.publicKey,
          senderSignature: Uint8List(64),
          body: Uint8List.fromList(
            utf8.encode('Meet at north bridge at 18:00'),
          ),
          paddingLength: 12,
        );
        final sigInput = computeSignatureInput(
          version: ProtocolConstants.protocolVersion,
          createdAtMs: createdAt,
          expiresAtMs: expiresAt,
          recipientX25519PublicKey: bob.encryption.publicKey,
          payload: unsignedInner,
        );
        final signature = (await aliceCrypto.sign(
          message: sigInput,
          privateKey: alice.signing.privateKey,
        )).valueOrNull!;

        final signedInner = InnerPlaintext(
          messageType: unsignedInner.messageType,
          senderEd25519PublicKey: unsignedInner.senderEd25519PublicKey,
          senderSignature: signature,
          body: unsignedInner.body,
          paddingLength: unsignedInner.paddingLength,
        );
        final plaintextBytes = encodeInnerPlaintext(signedInner).valueOrNull!;

        final eph =
            (await aliceCrypto.generateEncryptionKeyPair()).valueOrNull!;
        final nonce = aliceCrypto.randomBytes(24);
        final recipientTag = aliceCrypto.computeRecipientTag(
          recipientX25519PublicKey: bob.encryption.publicKey,
          dayNumber: dayNumber,
        );
        final sharedSecret = (await aliceCrypto.deriveSharedKey(
          localPrivateKey: eph.privateKey,
          remotePublicKey: bob.encryption.publicKey,
        )).valueOrNull!;
        final aeadKey = aliceCrypto.blake2b256(
          Uint8List.fromList(<int>[
            ...ProtocolConstants.domainAead,
            ...eph.publicKey,
            ...bob.encryption.publicKey,
          ]),
          key: sharedSecret,
        );
        final aad = computeEnvelopeAad(
          version: ProtocolConstants.protocolVersion,
          createdAtMs: createdAt,
          expiresAtMs: expiresAt,
          recipientTag: recipientTag,
        );
        final encrypted = (await aliceCrypto.aeadEncrypt(
          key: aeadKey,
          nonce: nonce,
          plaintext: plaintextBytes,
          associatedData: aad,
        )).valueOrNull!;

        final msgId = aliceCrypto.blake2b256(
          computeMsgIdInput(
            version: ProtocolConstants.protocolVersion,
            createdAtMs: createdAt,
            expiresAtMs: expiresAt,
            recipientTag: recipientTag,
            ephemeralPublicKey: eph.publicKey,
            nonce: nonce,
            ciphertext: encrypted.ciphertext,
          ),
        );

        final envelope = Envelope(
          msgId: msgId,
          createdAtMs: createdAt,
          expiresAtMs: expiresAt,
          hopsLeft: ProtocolConstants.defaultMaxHops,
          recipientTag: recipientTag,
          ephemeralPublicKey: eph.publicKey,
          nonce: nonce,
          ciphertext: encrypted.ciphertext,
        );

        // Relay encodes, decodes, validates, decrements hops, and forwards.
        final relayedBytes = encodeEnvelope(envelope.decrementHops());
        final receivedEnv = decodeEnvelope(relayedBytes).valueOrNull!;
        expect(
          validateEnvelope(
            receivedEnv,
            nowEpochMs: createdAt + 5000,
            blake2b256: bobCrypto.blake2b256,
          ).isOk,
          isTrue,
        );

        // Bob derives AEAD key and decrypts.
        final bobShared = (await bobCrypto.deriveSharedKey(
          localPrivateKey: bob.encryption.privateKey,
          remotePublicKey: receivedEnv.ephemeralPublicKey,
        )).valueOrNull!;
        final bobAeadKey = bobCrypto.blake2b256(
          Uint8List.fromList(<int>[
            ...ProtocolConstants.domainAead,
            ...receivedEnv.ephemeralPublicKey,
            ...bob.encryption.publicKey,
          ]),
          key: bobShared,
        );
        final bobAad = computeEnvelopeAad(
          version: receivedEnv.version,
          createdAtMs: receivedEnv.createdAtMs,
          expiresAtMs: receivedEnv.expiresAtMs,
          recipientTag: receivedEnv.recipientTag,
        );
        final decryptedBytes = (await bobCrypto.aeadDecrypt(
          key: bobAeadKey,
          nonce: receivedEnv.nonce,
          ciphertext: receivedEnv.ciphertext,
          associatedData: bobAad,
        )).valueOrNull!;

        final decodedInner = decodeInnerPlaintext(decryptedBytes).valueOrNull!;
        expect(decodedInner.bodyAsUtf8, 'Meet at north bridge at 18:00');

        // Bob verifies Alice's signature bound to Bob's X25519 public key.
        final verifyInputBob = computeSignatureInput(
          version: receivedEnv.version,
          createdAtMs: receivedEnv.createdAtMs,
          expiresAtMs: receivedEnv.expiresAtMs,
          recipientX25519PublicKey: bob.encryption.publicKey,
          payload: decodedInner,
        );
        expect(
          (await bobCrypto.verify(
            message: verifyInputBob,
            signature: decodedInner.senderSignature,
            publicKey: alice.signing.publicKey,
          )).valueOrNull,
          isTrue,
        );

        // Surreptitious forwarding check: Carol verifying with Carol's public key fails!
        final verifyInputCarol = computeSignatureInput(
          version: receivedEnv.version,
          createdAtMs: receivedEnv.createdAtMs,
          expiresAtMs: receivedEnv.expiresAtMs,
          recipientX25519PublicKey: carol.encryption.publicKey,
          payload: decodedInner,
        );
        expect(
          (await carolCrypto.verify(
            message: verifyInputCarol,
            signature: decodedInner.senderSignature,
            publicKey: alice.signing.publicKey,
          )).valueOrNull,
          isFalse,
        );
      },
    );
  });
}
