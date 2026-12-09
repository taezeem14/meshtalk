import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/crypto/crypto_service.dart';
import 'package:meshtalk/core/crypto/envelope_crypto.dart';
import 'package:meshtalk/core/crypto/fake_crypto_service.dart';
import 'package:meshtalk/core/models/envelope.dart';
import 'package:meshtalk/core/models/inner_plaintext.dart';
import 'package:meshtalk/core/protocol/envelope_codec.dart';
import 'package:meshtalk/core/protocol/inner_plaintext_codec.dart';
import 'package:meshtalk/core/protocol/protocol_constants.dart';
import 'package:meshtalk/core/utils/result.dart';

void main() {
  late FakeCryptoService crypto;
  late EnvelopeCrypto envelopeCrypto;
  late IdentityKeyBundle alice;
  late IdentityKeyBundle bob;
  late IdentityKeyBundle carol;

  const baseCreatedAtMs = 1770000000000;
  const baseExpiresAtMs = baseCreatedAtMs + ProtocolConstants.defaultTtlMs;

  setUp(() async {
    crypto = FakeCryptoService(seed: 0xC0FFEE42);
    envelopeCrypto = EnvelopeCrypto(crypto);
    alice = (await crypto.generateIdentity()).valueOrNull!;
    bob = (await crypto.generateIdentity()).valueOrNull!;
    carol = (await crypto.generateIdentity()).valueOrNull!;
  });

  Uint8List flipByte(Uint8List source, int index) {
    final copy = Uint8List.fromList(source);
    copy[index] ^= 0x01;
    return copy;
  }

  group('EnvelopeCrypto sealMessage & openMessage', () {
    test('seals and opens UTF-8 text message round-trip', () async {
      const text = 'Hello MeshTalk — سلام دنیا — नमस्ते';
      final sealedResult = await envelopeCrypto.sealMessage(
        senderIdentity: alice,
        recipientX25519PublicKey: bob.encryption.publicKey,
        messageType: InnerMessageType.textMessage,
        body: Uint8List.fromList(utf8.encode(text)),
        createdAtMs: baseCreatedAtMs,
        expiresAtMs: baseExpiresAtMs,
        hopsLeft: ProtocolConstants.defaultMaxHops,
        paddingLength: 16,
      );

      expect(sealedResult.isOk, isTrue);
      final envelope = sealedResult.valueOrNull!;
      expect(envelope.version, ProtocolConstants.protocolVersion);
      expect(envelope.hopsLeft, ProtocolConstants.defaultMaxHops);

      // Verify wire encode/decode + validation passes.
      final wire = encodeEnvelope(envelope);
      final decoded = decodeEnvelope(wire);
      expect(decoded.isOk, isTrue);
      final validated = validateEnvelope(
        decoded.valueOrNull!,
        nowEpochMs: baseCreatedAtMs + 1000,
        blake2b256: crypto.blake2b256,
      );
      expect(validated.isOk, isTrue);

      // Decrementing hops across relays must NOT break openMessage or msgId.
      final relayed = envelope.decrementHops().decrementHops();
      expect(relayed.hopsLeft, ProtocolConstants.defaultMaxHops - 2);
      expect(relayed.msgId, envelope.msgId);

      final openedResult = await envelopeCrypto.openMessage(
        recipientIdentity: bob,
        envelope: relayed,
      );
      expect(openedResult.isOk, isTrue);
      final inner = openedResult.valueOrNull!;
      expect(inner.messageType, InnerMessageType.textMessage);
      expect(inner.bodyAsUtf8, text);
      expect(inner.senderEd25519PublicKey, alice.signing.publicKey);
      expect(inner.replyToMsgId, isNull);
      expect(inner.paddingLength, 16);
    });

    test('seals and opens text message with replyToMsgId', () async {
      final replyTarget = crypto.randomBytes(ProtocolConstants.msgIdBytes);
      final sealedResult = await envelopeCrypto.sealMessage(
        senderIdentity: alice,
        recipientX25519PublicKey: bob.encryption.publicKey,
        messageType: InnerMessageType.textMessage,
        body: Uint8List.fromList(utf8.encode('Replying to your message')),
        createdAtMs: baseCreatedAtMs,
        expiresAtMs: baseExpiresAtMs,
        hopsLeft: 5,
        replyToMsgId: replyTarget,
      );

      expect(sealedResult.isOk, isTrue);
      final openedResult = await envelopeCrypto.openMessage(
        recipientIdentity: bob,
        envelope: sealedResult.valueOrNull!,
      );
      expect(openedResult.isOk, isTrue);
      final inner = openedResult.valueOrNull!;
      expect(inner.hasReplyTo, isTrue);
      expect(inner.replyToMsgId, replyTarget);
      expect(inner.bodyAsUtf8, 'Replying to your message');
    });

    test('seals and opens signed delivery receipt', () async {
      final ackedMsgId = crypto.randomBytes(ProtocolConstants.msgIdBytes);
      final sealedResult = await envelopeCrypto.sealMessage(
        senderIdentity: bob,
        recipientX25519PublicKey: alice.encryption.publicKey,
        messageType: InnerMessageType.deliveryReceipt,
        body: ackedMsgId,
        createdAtMs: baseCreatedAtMs,
        expiresAtMs: baseCreatedAtMs + ProtocolConstants.receiptDefaultTtlMs,
        hopsLeft: 6,
      );

      expect(sealedResult.isOk, isTrue);
      final openedResult = await envelopeCrypto.openMessage(
        recipientIdentity: alice,
        envelope: sealedResult.valueOrNull!,
      );
      expect(openedResult.isOk, isTrue);
      final inner = openedResult.valueOrNull!;
      expect(inner.messageType, InnerMessageType.deliveryReceipt);
      expect(inner.body, ackedMsgId);
      expect(inner.senderEd25519PublicKey, bob.signing.publicKey);
    });

    test('rejects wrong recipient attempting to open envelope', () async {
      final sealed = (await envelopeCrypto.sealMessage(
        senderIdentity: alice,
        recipientX25519PublicKey: bob.encryption.publicKey,
        messageType: InnerMessageType.textMessage,
        body: Uint8List.fromList(utf8.encode('Only for Bob')),
        createdAtMs: baseCreatedAtMs,
        expiresAtMs: baseExpiresAtMs,
        hopsLeft: 4,
      )).valueOrNull!;

      final result = await envelopeCrypto.openMessage(
        recipientIdentity: carol,
        envelope: sealed,
      );
      expect(result.isErr, isTrue);
      expect(result.failureOrNull, isA<CryptoFailure>());
    });
  });

  group('EnvelopeCrypto tamper resistance', () {
    late Envelope validEnvelope;

    setUp(() async {
      validEnvelope = (await envelopeCrypto.sealMessage(
        senderIdentity: alice,
        recipientX25519PublicKey: bob.encryption.publicKey,
        messageType: InnerMessageType.textMessage,
        body: Uint8List.fromList(utf8.encode('Integrity protected payload')),
        createdAtMs: baseCreatedAtMs,
        expiresAtMs: baseExpiresAtMs,
        hopsLeft: 8,
      )).valueOrNull!;
    });

    test('rejects bit-flip on ciphertext', () async {
      final tampered = Envelope(
        msgId: validEnvelope.msgId,
        createdAtMs: validEnvelope.createdAtMs,
        expiresAtMs: validEnvelope.expiresAtMs,
        hopsLeft: validEnvelope.hopsLeft,
        recipientTag: validEnvelope.recipientTag,
        ephemeralPublicKey: validEnvelope.ephemeralPublicKey,
        nonce: validEnvelope.nonce,
        ciphertext: flipByte(validEnvelope.ciphertext, 0),
      );

      final result = await envelopeCrypto.openMessage(
        recipientIdentity: bob,
        envelope: tampered,
      );
      expect(result.isErr, isTrue);
      expect(result.failureOrNull, isA<CryptoFailure>());
    });

    test('rejects bit-flip on nonce', () async {
      final tampered = Envelope(
        msgId: validEnvelope.msgId,
        createdAtMs: validEnvelope.createdAtMs,
        expiresAtMs: validEnvelope.expiresAtMs,
        hopsLeft: validEnvelope.hopsLeft,
        recipientTag: validEnvelope.recipientTag,
        ephemeralPublicKey: validEnvelope.ephemeralPublicKey,
        nonce: flipByte(validEnvelope.nonce, 5),
        ciphertext: validEnvelope.ciphertext,
      );

      final result = await envelopeCrypto.openMessage(
        recipientIdentity: bob,
        envelope: tampered,
      );
      expect(result.isErr, isTrue);
      expect(result.failureOrNull, isA<CryptoFailure>());
    });

    test('rejects bit-flip on createdAtMs (AAD tamper)', () async {
      final tampered = Envelope(
        msgId: validEnvelope.msgId,
        createdAtMs: validEnvelope.createdAtMs + 1,
        expiresAtMs: validEnvelope.expiresAtMs,
        hopsLeft: validEnvelope.hopsLeft,
        recipientTag: validEnvelope.recipientTag,
        ephemeralPublicKey: validEnvelope.ephemeralPublicKey,
        nonce: validEnvelope.nonce,
        ciphertext: validEnvelope.ciphertext,
      );

      final result = await envelopeCrypto.openMessage(
        recipientIdentity: bob,
        envelope: tampered,
      );
      expect(result.isErr, isTrue);
      expect(result.failureOrNull, isA<CryptoFailure>());
    });

    test('rejects bit-flip on expiresAtMs (AAD tamper)', () async {
      final tampered = Envelope(
        msgId: validEnvelope.msgId,
        createdAtMs: validEnvelope.createdAtMs,
        expiresAtMs: validEnvelope.expiresAtMs + 1,
        hopsLeft: validEnvelope.hopsLeft,
        recipientTag: validEnvelope.recipientTag,
        ephemeralPublicKey: validEnvelope.ephemeralPublicKey,
        nonce: validEnvelope.nonce,
        ciphertext: validEnvelope.ciphertext,
      );

      final result = await envelopeCrypto.openMessage(
        recipientIdentity: bob,
        envelope: tampered,
      );
      expect(result.isErr, isTrue);
      expect(result.failureOrNull, isA<CryptoFailure>());
    });

    test('rejects bit-flip on recipientTag (AAD tamper)', () async {
      final tampered = Envelope(
        msgId: validEnvelope.msgId,
        createdAtMs: validEnvelope.createdAtMs,
        expiresAtMs: validEnvelope.expiresAtMs,
        hopsLeft: validEnvelope.hopsLeft,
        recipientTag: flipByte(validEnvelope.recipientTag, 3),
        ephemeralPublicKey: validEnvelope.ephemeralPublicKey,
        nonce: validEnvelope.nonce,
        ciphertext: validEnvelope.ciphertext,
      );

      final result = await envelopeCrypto.openMessage(
        recipientIdentity: bob,
        envelope: tampered,
      );
      expect(result.isErr, isTrue);
      expect(result.failureOrNull, isA<CryptoFailure>());
    });

    test('rejects bit-flip on ephemeralPublicKey', () async {
      final tampered = Envelope(
        msgId: validEnvelope.msgId,
        createdAtMs: validEnvelope.createdAtMs,
        expiresAtMs: validEnvelope.expiresAtMs,
        hopsLeft: validEnvelope.hopsLeft,
        recipientTag: validEnvelope.recipientTag,
        ephemeralPublicKey: flipByte(validEnvelope.ephemeralPublicKey, 7),
        nonce: validEnvelope.nonce,
        ciphertext: validEnvelope.ciphertext,
      );

      final result = await envelopeCrypto.openMessage(
        recipientIdentity: bob,
        envelope: tampered,
      );
      expect(result.isErr, isTrue);
      expect(result.failureOrNull, isA<CryptoFailure>());
    });

    test('rejects bit-flip on msgId', () async {
      final tampered = Envelope(
        msgId: flipByte(validEnvelope.msgId, 0),
        createdAtMs: validEnvelope.createdAtMs,
        expiresAtMs: validEnvelope.expiresAtMs,
        hopsLeft: validEnvelope.hopsLeft,
        recipientTag: validEnvelope.recipientTag,
        ephemeralPublicKey: validEnvelope.ephemeralPublicKey,
        nonce: validEnvelope.nonce,
        ciphertext: validEnvelope.ciphertext,
      );

      final result = await envelopeCrypto.openMessage(
        recipientIdentity: bob,
        envelope: tampered,
      );
      expect(result.isErr, isTrue);
      expect(result.failureOrNull?.code, 'MSG_ID_MISMATCH');
    });

    test(
      'rejects surreptitious forwarding (Bob re-encrypts Alice inner plaintext to Carol)',
      () async {
        // 1. Alice sends a legitimate message to Bob.
        final original = (await envelopeCrypto.sealMessage(
          senderIdentity: alice,
          recipientX25519PublicKey: bob.encryption.publicKey,
          messageType: InnerMessageType.textMessage,
          body: Uint8List.fromList(utf8.encode('Confidential note for Bob')),
          createdAtMs: baseCreatedAtMs,
          expiresAtMs: baseExpiresAtMs,
          hopsLeft: 8,
        )).valueOrNull!;

        // 2. Bob decrypts Alice's inner plaintext (contains Alice's signature
        //    over Bob's X25519 public key).
        final bobOpened = (await envelopeCrypto.openMessage(
          recipientIdentity: bob,
          envelope: original,
        )).valueOrNull!;
        final stolenInnerBytes = encodeInnerPlaintext(bobOpened).valueOrNull!;

        // 3. Malicious Bob constructs a brand-new, validly encrypted envelope
        //    addressed to Carol wrapping Alice's signed inner plaintext.
        const dayNumber = baseCreatedAtMs ~/ Duration.millisecondsPerDay;
        final carolTag = crypto.computeRecipientTag(
          recipientX25519PublicKey: carol.encryption.publicKey,
          dayNumber: dayNumber,
        );
        final ephemeral =
            (await crypto.generateEncryptionKeyPair()).valueOrNull!;
        final shared = (await crypto.deriveSharedKey(
          localPrivateKey: ephemeral.privateKey,
          remotePublicKey: carol.encryption.publicKey,
        )).valueOrNull!;

        final domain = ProtocolConstants.domainAead;
        final kdfInput = Uint8List(domain.length + 64)
          ..setRange(0, domain.length, domain)
          ..setRange(domain.length, domain.length + 32, ephemeral.publicKey)
          ..setRange(
            domain.length + 32,
            domain.length + 64,
            carol.encryption.publicKey,
          );
        final aeadKey = crypto.blake2b256(kdfInput, key: shared);
        final nonce = crypto.randomBytes(ProtocolConstants.nonceBytes);
        final aad = computeEnvelopeAad(
          version: ProtocolConstants.protocolVersion,
          createdAtMs: baseCreatedAtMs,
          expiresAtMs: baseExpiresAtMs,
          recipientTag: carolTag,
        );
        final reEncrypted = (await crypto.aeadEncrypt(
          key: aeadKey,
          nonce: nonce,
          plaintext: stolenInnerBytes,
          associatedData: aad,
        )).valueOrNull!;
        final forgedMsgId = crypto.blake2b256(
          computeMsgIdInput(
            version: ProtocolConstants.protocolVersion,
            createdAtMs: baseCreatedAtMs,
            expiresAtMs: baseExpiresAtMs,
            recipientTag: carolTag,
            ephemeralPublicKey: ephemeral.publicKey,
            nonce: reEncrypted.nonce,
            ciphertext: reEncrypted.ciphertext,
          ),
        );
        final forwardedEnvelope = Envelope(
          msgId: forgedMsgId,
          createdAtMs: baseCreatedAtMs,
          expiresAtMs: baseExpiresAtMs,
          hopsLeft: 8,
          recipientTag: carolTag,
          ephemeralPublicKey: ephemeral.publicKey,
          nonce: reEncrypted.nonce,
          ciphertext: reEncrypted.ciphertext,
        );

        // 4. Carol attempts to open: AEAD passes, but Ed25519 verification MUST
        //    fail because Alice signed Bob's X25519 key, not Carol's.
        final carolResult = await envelopeCrypto.openMessage(
          recipientIdentity: carol,
          envelope: forwardedEnvelope,
        );
        expect(carolResult.isErr, isTrue);
        expect(carolResult.failureOrNull, isA<CryptoFailure>());
        expect(carolResult.failureOrNull?.code, 'INVALID_SENDER_SIGNATURE');
      },
    );
  });

  group('EnvelopeCrypto matchesRecipientTagWindow', () {
    test('matches day-1, day, day+1 and rejects day-2 and day+2', () {
      const today = 20500;
      final pub = bob.encryption.publicKey;

      final tagDayMinus2 = crypto.computeRecipientTag(
        recipientX25519PublicKey: pub,
        dayNumber: today - 2,
      );
      final tagDayMinus1 = crypto.computeRecipientTag(
        recipientX25519PublicKey: pub,
        dayNumber: today - 1,
      );
      final tagToday = crypto.computeRecipientTag(
        recipientX25519PublicKey: pub,
        dayNumber: today,
      );
      final tagDayPlus1 = crypto.computeRecipientTag(
        recipientX25519PublicKey: pub,
        dayNumber: today + 1,
      );
      final tagDayPlus2 = crypto.computeRecipientTag(
        recipientX25519PublicKey: pub,
        dayNumber: today + 2,
      );
      final otherUserTag = crypto.computeRecipientTag(
        recipientX25519PublicKey: carol.encryption.publicKey,
        dayNumber: today,
      );

      expect(
        envelopeCrypto.matchesRecipientTagWindow(
          recipientX25519PublicKey: pub,
          tag: tagDayMinus1,
          currentDayNumber: today,
        ),
        isTrue,
      );
      expect(
        envelopeCrypto.matchesRecipientTagWindow(
          recipientX25519PublicKey: pub,
          tag: tagToday,
          currentDayNumber: today,
        ),
        isTrue,
      );
      expect(
        envelopeCrypto.matchesRecipientTagWindow(
          recipientX25519PublicKey: pub,
          tag: tagDayPlus1,
          currentDayNumber: today,
        ),
        isTrue,
      );
      expect(
        envelopeCrypto.matchesRecipientTagWindow(
          recipientX25519PublicKey: pub,
          tag: tagDayMinus2,
          currentDayNumber: today,
        ),
        isFalse,
      );
      expect(
        envelopeCrypto.matchesRecipientTagWindow(
          recipientX25519PublicKey: pub,
          tag: tagDayPlus2,
          currentDayNumber: today,
        ),
        isFalse,
      );
      expect(
        envelopeCrypto.matchesRecipientTagWindow(
          recipientX25519PublicKey: pub,
          tag: otherUserTag,
          currentDayNumber: today,
        ),
        isFalse,
      );
    });

    test('handles day 0 boundary and invalid lengths safely', () {
      final pub = bob.encryption.publicKey;
      final tagDay0 = crypto.computeRecipientTag(
        recipientX25519PublicKey: pub,
        dayNumber: 0,
      );
      final tagDay1 = crypto.computeRecipientTag(
        recipientX25519PublicKey: pub,
        dayNumber: 1,
      );
      final tagDay2 = crypto.computeRecipientTag(
        recipientX25519PublicKey: pub,
        dayNumber: 2,
      );

      expect(
        envelopeCrypto.matchesRecipientTagWindow(
          recipientX25519PublicKey: pub,
          tag: tagDay0,
          currentDayNumber: 0,
        ),
        isTrue,
      );
      expect(
        envelopeCrypto.matchesRecipientTagWindow(
          recipientX25519PublicKey: pub,
          tag: tagDay1,
          currentDayNumber: 0,
        ),
        isTrue,
      );
      expect(
        envelopeCrypto.matchesRecipientTagWindow(
          recipientX25519PublicKey: pub,
          tag: tagDay2,
          currentDayNumber: 0,
        ),
        isFalse,
      );
      expect(
        envelopeCrypto.matchesRecipientTagWindow(
          recipientX25519PublicKey: Uint8List(16),
          tag: tagDay0,
          currentDayNumber: 0,
        ),
        isFalse,
      );
      expect(
        envelopeCrypto.matchesRecipientTagWindow(
          recipientX25519PublicKey: pub,
          tag: Uint8List(4),
          currentDayNumber: 0,
        ),
        isFalse,
      );
      expect(
        envelopeCrypto.matchesRecipientTagWindow(
          recipientX25519PublicKey: pub,
          tag: tagDay0,
          currentDayNumber: -1,
        ),
        isFalse,
      );
    });
  });

  group('EnvelopeCrypto encrypted identity backup', () {
    const validPassphrase = 'correct-horse-battery-staple';

    test('encrypts, serializes, deserializes, and decrypts backup', () async {
      const displayName = 'فاطمہ / Priya / Alice';
      final encResult = await envelopeCrypto.encryptIdentityBackup(
        identity: alice,
        displayName: displayName,
        passphrase: validPassphrase,
      );
      expect(encResult.isOk, isTrue);
      final blob = encResult.valueOrNull!;
      expect(blob.version, EnvelopeCrypto.backupVersion);
      expect(blob.salt.length, CryptoConstants.argon2SaltBytes);
      expect(blob.nonce.length, CryptoConstants.xChaCha20NonceBytes);

      final encoded = envelopeCrypto.encodeBackupBlob(blob);
      expect(utf8.decode(encoded.sublist(0, 4)), 'MTBK');

      final decodedResult = envelopeCrypto.decodeBackupBlob(encoded);
      expect(decodedResult.isOk, isTrue);
      expect(decodedResult.valueOrNull, blob);

      final decResult = await envelopeCrypto.decryptIdentityBackup(
        blob: decodedResult.valueOrNull!,
        passphrase: validPassphrase,
      );
      expect(decResult.isOk, isTrue);
      final restored = decResult.valueOrNull!;
      expect(restored.identity, alice);
      expect(restored.displayName, displayName);
    });

    test('rejects passphrase shorter than 8 characters', () async {
      final result = await envelopeCrypto.encryptIdentityBackup(
        identity: alice,
        displayName: 'Alice',
        passphrase: '1234567',
      );
      expect(result.isErr, isTrue);
      expect(result.failureOrNull, isA<ValidationFailure>());
      expect(result.failureOrNull?.code, 'PASSPHRASE_TOO_SHORT');
    });

    test('rejects wrong passphrase on decrypt', () async {
      final blob = (await envelopeCrypto.encryptIdentityBackup(
        identity: alice,
        displayName: 'Alice',
        passphrase: validPassphrase,
      )).valueOrNull!;

      final result = await envelopeCrypto.decryptIdentityBackup(
        blob: blob,
        passphrase: 'wrong-passphrase-123',
      );
      expect(result.isErr, isTrue);
      expect(result.failureOrNull, isA<CryptoFailure>());
      expect(result.failureOrNull?.code, 'AEAD_AUTH_FAILED');
    });

    test('rejects empty passphrase on decrypt', () async {
      final blob = (await envelopeCrypto.encryptIdentityBackup(
        identity: alice,
        displayName: 'Alice',
        passphrase: validPassphrase,
      )).valueOrNull!;

      final result = await envelopeCrypto.decryptIdentityBackup(
        blob: blob,
        passphrase: '',
      );
      expect(result.isErr, isTrue);
      expect(result.failureOrNull, isA<ValidationFailure>());
    });

    test('rejects tampered backup salt, nonce, and ciphertext', () async {
      final blob = (await envelopeCrypto.encryptIdentityBackup(
        identity: alice,
        displayName: 'Alice',
        passphrase: validPassphrase,
      )).valueOrNull!;

      final tamperedSalt = EncryptedBackupBlob(
        version: blob.version,
        salt: flipByte(blob.salt, 0),
        nonce: blob.nonce,
        ciphertext: blob.ciphertext,
      );
      final tamperedNonce = EncryptedBackupBlob(
        version: blob.version,
        salt: blob.salt,
        nonce: flipByte(blob.nonce, 0),
        ciphertext: blob.ciphertext,
      );
      final tamperedCipher = EncryptedBackupBlob(
        version: blob.version,
        salt: blob.salt,
        nonce: blob.nonce,
        ciphertext: flipByte(blob.ciphertext, 0),
      );

      for (final badBlob in <EncryptedBackupBlob>[
        tamperedSalt,
        tamperedNonce,
        tamperedCipher,
      ]) {
        final result = await envelopeCrypto.decryptIdentityBackup(
          blob: badBlob,
          passphrase: validPassphrase,
        );
        expect(result.isErr, isTrue);
        expect(result.failureOrNull, isA<CryptoFailure>());
      }
    });

    test('decodeBackupBlob rejects malformed byte buffers', () async {
      final validBlob = (await envelopeCrypto.encryptIdentityBackup(
        identity: alice,
        displayName: 'Alice',
        passphrase: validPassphrase,
      )).valueOrNull!;
      final validBytes = encodeBackupBlob(validBlob);

      // Too short
      expect(decodeBackupBlob(Uint8List(10)).isErr, isTrue);

      // Bad magic
      final badMagic = Uint8List.fromList(validBytes)..[0] = 0x58;
      expect(
        decodeBackupBlob(badMagic).failureOrNull?.code,
        'INVALID_BACKUP_MAGIC',
      );

      // Unsupported version
      final badVersion = Uint8List.fromList(validBytes)..[4] = 0x02;
      expect(
        decodeBackupBlob(badVersion).failureOrNull?.code,
        'UNSUPPORTED_BACKUP_VERSION',
      );

      // Trailing extra byte (length mismatch)
      final withExtra = Uint8List(validBytes.length + 1)
        ..setRange(0, validBytes.length, validBytes);
      expect(
        decodeBackupBlob(withExtra).failureOrNull?.code,
        'BACKUP_LENGTH_MISMATCH',
      );

      // Truncated ciphertext
      final truncated = validBytes.sublist(0, validBytes.length - 1);
      expect(
        decodeBackupBlob(truncated).failureOrNull?.code,
        'BACKUP_LENGTH_MISMATCH',
      );

      // Oversized buffer
      final oversized = Uint8List(65537);
      expect(
        decodeBackupBlob(oversized).failureOrNull?.code,
        'BACKUP_TOO_LARGE',
      );
    });
  });

  group('EnvelopeCrypto input validation', () {
    test('rejects invalid sealMessage arguments cleanly', () async {
      // Expired / invalid TTL
      final badExpiry = await envelopeCrypto.sealMessage(
        senderIdentity: alice,
        recipientX25519PublicKey: bob.encryption.publicKey,
        messageType: InnerMessageType.textMessage,
        body: Uint8List.fromList(utf8.encode('hi')),
        createdAtMs: baseCreatedAtMs,
        expiresAtMs: baseCreatedAtMs,
        hopsLeft: 4,
      );
      expect(badExpiry.isErr, isTrue);
      expect(badExpiry.failureOrNull, isA<ValidationFailure>());

      // Exceeds max hops
      final badHops = await envelopeCrypto.sealMessage(
        senderIdentity: alice,
        recipientX25519PublicKey: bob.encryption.publicKey,
        messageType: InnerMessageType.textMessage,
        body: Uint8List.fromList(utf8.encode('hi')),
        createdAtMs: baseCreatedAtMs,
        expiresAtMs: baseExpiresAtMs,
        hopsLeft: ProtocolConstants.defaultMaxHops + 1,
      );
      expect(badHops.isErr, isTrue);
      expect(badHops.failureOrNull?.code, 'HOPS_EXCEEDED');

      // Invalid receipt body length
      final badReceipt = await envelopeCrypto.sealMessage(
        senderIdentity: alice,
        recipientX25519PublicKey: bob.encryption.publicKey,
        messageType: InnerMessageType.deliveryReceipt,
        body: Uint8List(16),
        createdAtMs: baseCreatedAtMs,
        expiresAtMs: baseExpiresAtMs,
        hopsLeft: 4,
      );
      expect(badReceipt.isErr, isTrue);
      expect(badReceipt.failureOrNull, isA<ProtocolFailure>());
    });
  });
}
