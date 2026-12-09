import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/crypto/fake_crypto_service.dart';
import 'package:meshtalk/core/models/envelope.dart';
import 'package:meshtalk/core/models/inner_plaintext.dart';
import 'package:meshtalk/core/models/peer_summary.dart';
import 'package:meshtalk/core/models/sync_frame.dart';
import 'package:meshtalk/core/protocol/envelope_codec.dart';
import 'package:meshtalk/core/protocol/inner_plaintext_codec.dart';
import 'package:meshtalk/core/protocol/protocol_constants.dart';
import 'package:meshtalk/core/protocol/sync_frame_codec.dart';
import 'package:meshtalk/core/utils/redacted_logger.dart';

Uint8List _filledBytes(int length, int startValue) {
  return Uint8List.fromList(
    List<int>.generate(length, (i) => (startValue + i) & 0xFF),
  );
}

Envelope _buildValidEnvelope({
  required FakeCryptoService crypto,
  int version = ProtocolConstants.protocolVersion,
  int createdAtMs = 1700000000000,
  int? expiresAtMs,
  int hopsLeft = ProtocolConstants.defaultMaxHops,
  Uint8List? recipientTag,
  Uint8List? ephemeralPublicKey,
  Uint8List? nonce,
  Uint8List? ciphertext,
  Uint8List? overrideMsgId,
}) {
  final exp = expiresAtMs ?? (createdAtMs + ProtocolConstants.defaultTtlMs);
  final tag = recipientTag ?? _filledBytes(8, 0x10);
  final epk = ephemeralPublicKey ?? _filledBytes(32, 0x20);
  final n = nonce ?? _filledBytes(24, 0x40);
  final ct = ciphertext ?? _filledBytes(64, 0x60);
  final msgId =
      overrideMsgId ??
      crypto.blake2b256(
        computeMsgIdInput(
          version: version,
          createdAtMs: createdAtMs,
          expiresAtMs: exp,
          recipientTag: tag,
          ephemeralPublicKey: epk,
          nonce: n,
          ciphertext: ct,
        ),
      );
  return Envelope(
    version: version,
    msgId: msgId,
    createdAtMs: createdAtMs,
    expiresAtMs: exp,
    hopsLeft: hopsLeft,
    recipientTag: tag,
    ephemeralPublicKey: epk,
    nonce: n,
    ciphertext: ct,
  );
}

void main() {
  late FakeCryptoService crypto;

  setUp(() {
    crypto = FakeCryptoService(seed: 42);
  });

  group('ProtocolConstants', () {
    test('match docs/PROTOCOL.md byte-for-byte', () {
      expect(ProtocolConstants.protocolVersion, 0x01);
      expect(ProtocolConstants.innerVersion, 0x01);
      expect(ProtocolConstants.envelopeHeaderBytes, 116);
      expect(ProtocolConstants.maxEnvelopeBytes, 16384);
      expect(ProtocolConstants.maxPlaintextBytes, 2048);
      expect(ProtocolConstants.aeadTagBytes, 16);
      expect(ProtocolConstants.minEnvelopeBytes, 132);
      expect(ProtocolConstants.maxCiphertextBytes, 2064);
      expect(ProtocolConstants.defaultMaxHops, 8);
      expect(ProtocolConstants.defaultTtlMs, 86400000);
      expect(ProtocolConstants.receiptDefaultTtlMs, 43200000);
      expect(ProtocolConstants.maxTtlMs, 259200000);
      expect(ProtocolConstants.maxClockSkewFutureMs, 900000);
      expect(ProtocolConstants.exactInventoryThreshold, 128);
      expect(ProtocolConstants.maxBloomFilterBytes, 8192);
      expect(ProtocolConstants.maxSyncBatchSize, 64);
      expect(ProtocolConstants.maxWantCount, 256);
      expect(ProtocolConstants.frameHello, 0x10);
      expect(ProtocolConstants.frameInventory, 0x11);
      expect(ProtocolConstants.frameWant, 0x12);
      expect(ProtocolConstants.frameEnvelope, 0x13);
      expect(ProtocolConstants.frameAck, 0x14);
      expect(ProtocolConstants.frameDone, 0x15);
      expect(ProtocolConstants.frameError, 0x16);

      expect(
        utf8.decode(ProtocolConstants.domainMsgId),
        'meshtalk-v1-msgid',
      );
      expect(
        utf8.decode(ProtocolConstants.domainAead),
        'meshtalk-v1-aead',
      );
      expect(utf8.decode(ProtocolConstants.domainSig), 'meshtalk-v1-sig');
      expect(
        utf8.decode(ProtocolConstants.domainRecipientTag),
        'meshtalk-v1-rtag',
      );
      expect(
        utf8.decode(ProtocolConstants.domainSafetyNumber),
        'meshtalk-v1-safety',
      );
    });
  });

  group('Envelope model & codec', () {
    test('defensively copies inputs and exposes redacted toString', () {
      final msgId = _filledBytes(32, 0xAA);
      final tag = _filledBytes(8, 0x11);
      final epk = _filledBytes(32, 0x22);
      final nonce = _filledBytes(24, 0x33);
      final ct = _filledBytes(48, 0x44);

      final env = Envelope(
        msgId: msgId,
        createdAtMs: 1700000000000,
        expiresAtMs: 1700086400000,
        hopsLeft: 8,
        recipientTag: tag,
        ephemeralPublicKey: epk,
        nonce: nonce,
        ciphertext: ct,
      );

      // Mutating original buffers must not affect Envelope.
      msgId[0] ^= 0xFF;
      ct[0] ^= 0xFF;
      expect(env.msgId[0], 0xAA);
      expect(env.ciphertext[0], 0x44);

      // Returned buffers are unmodifiable.
      expect(() => env.msgId[0] = 0, throwsUnsupportedError);
      expect(() => env.ciphertext[0] = 0, throwsUnsupportedError);

      expect(env.msgIdHex.length, 64);
      expect(env.msgIdHex, env.msgIdHex.toLowerCase());
      expect(env.totalByteLength, 116 + 48);
      expect(env.isExpired(1700086399999), isFalse);
      expect(env.isExpired(1700086400000), isTrue);

      final str = env.toString();
      expect(str, contains(redactTag(env.msgId)));
      expect(str, isNot(contains(env.msgIdHex)));
      expect(str, contains('hopsLeft: 8'));
      expect(str, contains('sizeBytes: 164'));
    });

    test('encodes exact wire offsets and round-trips cleanly', () {
      final env = _buildValidEnvelope(crypto: crypto);
      final encoded = encodeEnvelope(env);

      expect(encoded.length, env.totalByteLength);
      expect(encoded[0], ProtocolConstants.protocolVersion);
      expect(encoded.sublist(1, 33), env.msgId);

      final bd = ByteData.sublistView(encoded);
      expect(bd.getUint64(33), env.createdAtMs);
      expect(bd.getUint64(41), env.expiresAtMs);
      expect(encoded[49], env.hopsLeft);
      expect(encoded.sublist(50, 58), env.recipientTag);
      expect(encoded.sublist(58, 90), env.ephemeralPublicKey);
      expect(encoded.sublist(90, 114), env.nonce);
      expect(bd.getUint16(114), env.ciphertext.length);
      expect(encoded.sublist(116), env.ciphertext);

      final decoded = decodeEnvelope(encoded);
      expect(decoded.isOk, isTrue);
      expect(decoded.valueOrNull, env);
      expect(decoded.valueOrNull.hashCode, env.hashCode);
    });

    test('msgId remains invariant across decrementHops()', () {
      final env = _buildValidEnvelope(crypto: crypto);
      var current = env;

      for (var expectedHops = 7; expectedHops >= 0; expectedHops--) {
        current = current.decrementHops();
        expect(current.hopsLeft, expectedHops);
        expect(current.msgId, env.msgId);

        final encoded = encodeEnvelope(current);
        final decoded = decodeEnvelope(encoded);
        expect(decoded.isOk, isTrue);

        final validated = validateEnvelope(
          decoded.valueOrNull!,
          nowEpochMs: env.createdAtMs + 1000,
          blake2b256: crypto.blake2b256,
        );
        expect(validated.isOk, isTrue);
      }

      // Clamping at 0.
      final clamped = current.decrementHops();
      expect(clamped.hopsLeft, 0);
      expect(clamped.msgId, env.msgId);
    });

    test('computeEnvelopeAad is exact 25 bytes and deterministic', () {
      final tag = _filledBytes(8, 0x7A);
      final aad1 = computeEnvelopeAad(
        version: 0x01,
        createdAtMs: 1700000000123,
        expiresAtMs: 1700086400123,
        recipientTag: tag,
      );
      final aad2 = computeEnvelopeAad(
        version: 0x01,
        createdAtMs: 1700000000123,
        expiresAtMs: 1700086400123,
        recipientTag: tag,
      );

      expect(aad1.length, 25);
      expect(aad1, aad2);
      expect(aad1[0], 0x01);
      final bd = ByteData.sublistView(aad1);
      expect(bd.getUint64(1), 1700000000123);
      expect(bd.getUint64(9), 1700086400123);
      expect(aad1.sublist(17, 25), tag);
    });

    test('constantTimeEquals compares every byte accurately', () {
      final a = _filledBytes(32, 0x01);
      final b = _filledBytes(32, 0x01);
      expect(constantTimeEquals(a, b), isTrue);

      b[0] ^= 0x01;
      expect(constantTimeEquals(a, b), isFalse);

      b[0] ^= 0x01;
      b[31] ^= 0x80;
      expect(constantTimeEquals(a, b), isFalse);

      expect(constantTimeEquals(a, _filledBytes(31, 0x01)), isFalse);
    });

    test('decodeEnvelope enforces every rejection rule', () {
      final valid = encodeEnvelope(_buildValidEnvelope(crypto: crypto));

      // Rule 1: too short / too large
      expect(decodeEnvelope(Uint8List(0)).isErr, isTrue);
      expect(decodeEnvelope(Uint8List(131)).isErr, isTrue);
      expect(decodeEnvelope(Uint8List(16385)).isErr, isTrue);

      // Rule 2: version != 0x01
      final badVersion = Uint8List.fromList(valid)..[0] = 0x02;
      expect(
        decodeEnvelope(badVersion).failureOrNull?.code,
        'UNSUPPORTED_VERSION',
      );

      // Rule 3: trailing or truncated bytes
      final trailing = Uint8List.fromList(<int>[...valid, 0x00]);
      expect(
        decodeEnvelope(trailing).failureOrNull?.code,
        'ENVELOPE_LENGTH_MISMATCH',
      );
      final truncated = valid.sublist(0, valid.length - 1);
      expect(
        decodeEnvelope(truncated).failureOrNull?.code,
        'ENVELOPE_LENGTH_MISMATCH',
      );

      // Rule 4: ciphertextLen < 16 or > 2064
      final shortCt = Uint8List(132);
      shortCt[0] = 0x01;
      ByteData.sublistView(shortCt)
        ..setUint64(33, 1000)
        ..setUint64(41, 2000)
        ..setUint16(114, 15);
      expect(
        decodeEnvelope(shortCt).failureOrNull?.code,
        'INVALID_CIPHERTEXT_LENGTH',
      );

      final oversizeCtEnv = _buildValidEnvelope(
        crypto: crypto,
        ciphertext: _filledBytes(ProtocolConstants.maxCiphertextBytes + 1, 1),
      );
      expect(
        decodeEnvelope(encodeEnvelope(oversizeCtEnv)).failureOrNull?.code,
        'INVALID_CIPHERTEXT_LENGTH',
      );

      // Boundary: maxCiphertextBytes (2064) succeeds
      final maxCtEnv = _buildValidEnvelope(
        crypto: crypto,
        ciphertext: _filledBytes(ProtocolConstants.maxCiphertextBytes, 1),
      );
      expect(decodeEnvelope(encodeEnvelope(maxCtEnv)).isOk, isTrue);

      // Rule 5: hopsLeft > 8
      final badHops = Uint8List.fromList(valid)..[49] = 9;
      expect(decodeEnvelope(badHops).failureOrNull?.code, 'HOPS_EXCEEDED');

      // Rule 6: expiresAt <= createdAt
      final equalExpiry = Uint8List.fromList(valid);
      ByteData.sublistView(equalExpiry).setUint64(41, 1700000000000);
      expect(decodeEnvelope(equalExpiry).failureOrNull?.code, 'INVALID_EXPIRY');

      // Rule 7: TTL > 72h
      final overTtl = Uint8List.fromList(valid);
      ByteData.sublistView(overTtl).setUint64(
        41,
        1700000000000 + ProtocolConstants.maxTtlMs + 1,
      );
      expect(decodeEnvelope(overTtl).failureOrNull?.code, 'TTL_EXCEEDED');

      // High-bit uint64 timestamp guard
      final highBitTs = Uint8List.fromList(valid);
      highBitTs[33] = 0x80;
      expect(
        decodeEnvelope(highBitTs).failureOrNull?.code,
        'INVALID_TIMESTAMP',
      );
    });

    test(
      'validateEnvelope enforces clock skew, expiry, TTL, hops, and msgId',
      () {
        const now = 1700000000000;

        // Exact +15m future skew is allowed.
        final maxSkewOk = _buildValidEnvelope(
          crypto: crypto,
          createdAtMs: now + ProtocolConstants.maxClockSkewFutureMs,
          expiresAtMs:
              now +
              ProtocolConstants.maxClockSkewFutureMs +
              ProtocolConstants.defaultTtlMs,
        );
        expect(
          validateEnvelope(
            maxSkewOk,
            nowEpochMs: now,
            blake2b256: crypto.blake2b256,
          ).isOk,
          isTrue,
        );

        // +15m + 1ms is rejected.
        final tooFuture = _buildValidEnvelope(
          crypto: crypto,
          createdAtMs: now + ProtocolConstants.maxClockSkewFutureMs + 1,
          expiresAtMs:
              now +
              ProtocolConstants.maxClockSkewFutureMs +
              1 +
              ProtocolConstants.defaultTtlMs,
        );
        expect(
          validateEnvelope(
            tooFuture,
            nowEpochMs: now,
            blake2b256: crypto.blake2b256,
          ).failureOrNull?.code,
          'CLOCK_SKEW_FUTURE',
        );

        // Expired envelope rejected (`expiresAt <= now`).
        final expired = _buildValidEnvelope(
          crypto: crypto,
          createdAtMs: now - 10000,
          expiresAtMs: now,
        );
        expect(
          validateEnvelope(
            expired,
            nowEpochMs: now,
            blake2b256: crypto.blake2b256,
          ).failureOrNull?.code,
          'ENVELOPE_EXPIRED',
        );

        // Exact 72h TTL accepted; 72h + 1ms rejected.
        final maxTtlOk = _buildValidEnvelope(
          crypto: crypto,
          expiresAtMs: now + ProtocolConstants.maxTtlMs,
        );
        expect(
          validateEnvelope(
            maxTtlOk,
            nowEpochMs: now,
            blake2b256: crypto.blake2b256,
          ).isOk,
          isTrue,
        );
        final overTtl = _buildValidEnvelope(
          crypto: crypto,
          expiresAtMs: now + ProtocolConstants.maxTtlMs + 1,
        );
        expect(
          validateEnvelope(
            overTtl,
            nowEpochMs: now,
            blake2b256: crypto.blake2b256,
          ).failureOrNull?.code,
          'TTL_EXCEEDED',
        );

        // Hops > 8 rejected.
        final tooManyHops = _buildValidEnvelope(
          crypto: crypto,
          hopsLeft: 9,
        );
        expect(
          validateEnvelope(
            tooManyHops,
            nowEpochMs: now,
            blake2b256: crypto.blake2b256,
          ).failureOrNull?.code,
          'HOPS_EXCEEDED',
        );

        // Tampered msgId rejected.
        final valid = _buildValidEnvelope(crypto: crypto);
        final badMsgIdBytes = Uint8List.fromList(valid.msgId)..[15] ^= 0x01;
        final badMsgIdEnv = _buildValidEnvelope(
          crypto: crypto,
          overrideMsgId: badMsgIdBytes,
        );
        expect(
          validateEnvelope(
            badMsgIdEnv,
            nowEpochMs: now,
            blake2b256: crypto.blake2b256,
          ).failureOrNull?.code,
          'MSG_ID_MISMATCH',
        );
      },
    );
  });

  group('InnerPlaintext model & codec', () {
    test('round-trips TEXT_MESSAGE with and without replyTo and padding', () {
      final senderPub = _filledBytes(32, 0x05);
      final sig = _filledBytes(64, 0x09);
      final replyTo = _filledBytes(32, 0xCC);
      final body = Uint8List.fromList(utf8.encode('Hello mesh 🌍'));

      final withoutReply = InnerPlaintext(
        messageType: InnerMessageType.textMessage,
        senderEd25519PublicKey: senderPub,
        senderSignature: sig,
        body: body,
        paddingLength: 17,
      );

      final encoded1 = encodeInnerPlaintext(withoutReply);
      expect(encoded1.isOk, isTrue);
      final bytes1 = encoded1.valueOrNull!;
      expect(bytes1[0], ProtocolConstants.innerVersion);
      expect(bytes1[1], InnerMessageType.textMessage.wireValue);
      expect(bytes1[98], 0x00);

      final decoded1 = decodeInnerPlaintext(bytes1);
      expect(decoded1.isOk, isTrue);
      expect(decoded1.valueOrNull, withoutReply);
      expect(decoded1.valueOrNull!.bodyAsUtf8, 'Hello mesh 🌍');

      // Redacted toString never leaks body or keys.
      final str = withoutReply.toString();
      expect(str, isNot(contains('Hello mesh')));
      expect(str, contains('[REDACTED 32B]'));
      expect(str, contains('[REDACTED 64B]'));

      final withReply = InnerPlaintext(
        messageType: InnerMessageType.textMessage,
        senderEd25519PublicKey: senderPub,
        senderSignature: sig,
        replyToMsgId: replyTo,
        body: body,
        paddingLength: 32,
      );
      final encoded2 = encodeInnerPlaintext(withReply);
      expect(encoded2.isOk, isTrue);
      expect(encoded2.valueOrNull![98], 0x01);
      final decoded2 = decodeInnerPlaintext(encoded2.valueOrNull!);
      expect(decoded2.isOk, isTrue);
      expect(decoded2.valueOrNull, withReply);
    });

    test('round-trips DELIVERY_RECEIPT with exact 32-byte body', () {
      final receipt = InnerPlaintext(
        messageType: InnerMessageType.deliveryReceipt,
        senderEd25519PublicKey: _filledBytes(32, 0x11),
        senderSignature: _filledBytes(64, 0x22),
        body: _filledBytes(32, 0x33),
        paddingLength: 8,
      );

      final encoded = encodeInnerPlaintext(receipt);
      expect(encoded.isOk, isTrue);
      final decoded = decodeInnerPlaintext(encoded.valueOrNull!);
      expect(decoded.isOk, isTrue);
      expect(decoded.valueOrNull, receipt);
    });

    test('enforces strict InnerPlaintext rejection rules', () {
      final valid = encodeInnerPlaintext(
        InnerPlaintext(
          messageType: InnerMessageType.textMessage,
          senderEd25519PublicKey: _filledBytes(32, 0x11),
          senderSignature: _filledBytes(64, 0x22),
          body: Uint8List.fromList(utf8.encode('hi')),
          paddingLength: 10,
        ),
      ).valueOrNull!;

      // Too short / too large
      expect(decodeInnerPlaintext(Uint8List(102)).isErr, isTrue);
      expect(decodeInnerPlaintext(Uint8List(2049)).isErr, isTrue);

      // Exact 2048 bytes allowed
      final exactMax = InnerPlaintext(
        messageType: InnerMessageType.textMessage,
        senderEd25519PublicKey: _filledBytes(32, 0x11),
        senderSignature: _filledBytes(64, 0x22),
        body: Uint8List.fromList(utf8.encode('a')),
        paddingLength: 2048 - 103 - 1,
      );
      final maxEncoded = encodeInnerPlaintext(exactMax);
      expect(maxEncoded.isOk, isTrue);
      expect(maxEncoded.valueOrNull!.length, 2048);
      expect(decodeInnerPlaintext(maxEncoded.valueOrNull!).isOk, isTrue);

      // 2049 bytes rejected at encode
      final overMax = InnerPlaintext(
        messageType: InnerMessageType.textMessage,
        senderEd25519PublicKey: _filledBytes(32, 0x11),
        senderSignature: _filledBytes(64, 0x22),
        body: Uint8List.fromList(utf8.encode('a')),
        paddingLength: 2048 - 103,
      );
      expect(
        encodeInnerPlaintext(overMax).failureOrNull?.code,
        'INNER_PLAINTEXT_TOO_LARGE',
      );

      // Unsupported version
      final badVer = Uint8List.fromList(valid)..[0] = 0x02;
      expect(
        decodeInnerPlaintext(badVer).failureOrNull?.code,
        'UNSUPPORTED_INNER_VERSION',
      );

      // Unknown messageType
      final badType = Uint8List.fromList(valid)..[1] = 0x03;
      expect(
        decodeInnerPlaintext(badType).failureOrNull?.code,
        'UNKNOWN_MESSAGE_TYPE',
      );

      // Reserved flags bit set
      final badFlags = Uint8List.fromList(valid)..[98] = 0x02;
      expect(
        decodeInnerPlaintext(badFlags).failureOrNull?.code,
        'RESERVED_FLAGS_SET',
      );

      // Non-zero padding byte
      final badPad = Uint8List.fromList(valid)..[valid.length - 1] = 0x01;
      expect(
        decodeInnerPlaintext(badPad).failureOrNull?.code,
        'NON_ZERO_PADDING',
      );

      // Invalid UTF-8 for TEXT_MESSAGE
      final badUtf8 = Uint8List.fromList(valid)
        ..[101] = 0xFF
        ..[102] = 0xFE;
      expect(
        decodeInnerPlaintext(badUtf8).failureOrNull?.code,
        'INVALID_UTF8',
      );

      // DELIVERY_RECEIPT with body length != 32
      final badReceipt = InnerPlaintext(
        messageType: InnerMessageType.deliveryReceipt,
        senderEd25519PublicKey: _filledBytes(32, 0x11),
        senderSignature: _filledBytes(64, 0x22),
        body: _filledBytes(31, 0x44),
      );
      expect(
        encodeInnerPlaintext(badReceipt).failureOrNull?.code,
        'INVALID_RECEIPT_BODY',
      );
    });

    test(
      'computeSignatureInput is deterministic and binds recipient + metadata',
      () {
        final recipientPubA = _filledBytes(32, 0xA0);
        final recipientPubB = _filledBytes(32, 0xB0);
        final replyTo = _filledBytes(32, 0xEE);

        final payload1 = InnerPlaintext(
          messageType: InnerMessageType.textMessage,
          senderEd25519PublicKey: _filledBytes(32, 0x01),
          senderSignature: _filledBytes(64, 0x00),
          replyToMsgId: replyTo,
          body: Uint8List.fromList(utf8.encode('secret')),
          paddingLength: 5,
        );
        final payload2 = InnerPlaintext(
          messageType: InnerMessageType.textMessage,
          senderEd25519PublicKey: _filledBytes(32, 0x01),
          senderSignature: _filledBytes(64, 0xFF), // different sig ignored
          replyToMsgId: replyTo,
          body: Uint8List.fromList(utf8.encode('secret')),
          paddingLength: 99, // different padding ignored
        );

        final sigIn1 = computeSignatureInput(
          version: 0x01,
          createdAtMs: 1700000000000,
          expiresAtMs: 1700086400000,
          recipientX25519PublicKey: recipientPubA,
          payload: payload1,
        );
        final sigIn2 = computeSignatureInput(
          version: 0x01,
          createdAtMs: 1700000000000,
          expiresAtMs: 1700086400000,
          recipientX25519PublicKey: recipientPubA,
          payload: payload2,
        );
        final sigInOtherRecipient = computeSignatureInput(
          version: 0x01,
          createdAtMs: 1700000000000,
          expiresAtMs: 1700086400000,
          recipientX25519PublicKey: recipientPubB,
          payload: payload1,
        );

        expect(sigIn1, sigIn2);
        expect(sigIn1, isNot(sigInOtherRecipient));
        expect(
          utf8.decode(sigIn1.sublist(0, 15)),
          'meshtalk-v1-sig',
        );
      },
    );
  });

  group('SyncFrame codec & PeerSummary', () {
    test('round-trips all 7 SyncFrame types cleanly', () {
      final rawEnv = encodeEnvelope(_buildValidEnvelope(crypto: crypto));
      final frames = <SyncFrame>[
        HelloFrame(
          protocolVersion: 0x01,
          sessionId: _filledBytes(16, 0x10),
          inventoryCount: 42,
          capabilitiesBitmask: 0x0003,
        ),
        HelloFrame(
          protocolVersion: 0x02, // allows version-mismatch handling in sync
          sessionId: _filledBytes(16, 0x20),
          inventoryCount: 0,
          capabilitiesBitmask: 0,
        ),
        InventoryFrame.exact(const <Uint8List>[]),
        InventoryFrame.exact(<Uint8List>[
          _filledBytes(32, 0x01),
          _filledBytes(32, 0x02),
        ]),
        InventoryFrame.bloom(
          salt: _filledBytes(16, 0x55),
          hashCount: 7,
          filterBytes: _filledBytes(512, 0xAA),
        ),
        WantFrame(<Uint8List>[_filledBytes(32, 0x77)]),
        EnvelopeFrame(rawEnv),
        AckFrame(msgId: _filledBytes(32, 0x99), status: AckStatus.stored),
        AckFrame(msgId: _filledBytes(32, 0x9A), status: AckStatus.duplicate),
        AckFrame(msgId: _filledBytes(32, 0x9B), status: AckStatus.rejected),
        const DoneFrame(),
        const ErrorFrame(SyncErrorCode.unsupportedVersion),
        const ErrorFrame(SyncErrorCode.malformedFrame),
        const ErrorFrame(SyncErrorCode.rateLimited),
        const ErrorFrame(SyncErrorCode.unexpectedFrame),
        const ErrorFrame(SyncErrorCode.internalError),
      ];

      for (final frame in frames) {
        final encoded = encodeSyncFrame(frame);
        expect(encoded.isOk, isTrue, reason: 'Failed encoding $frame');
        expect(encoded.valueOrNull![0], frame.frameTypeCode);

        final decoded = decodeSyncFrame(encoded.valueOrNull!);
        expect(decoded.isOk, isTrue, reason: 'Failed decoding $frame');
        expect(decoded.valueOrNull, frame);
        expect(decoded.valueOrNull.hashCode, frame.hashCode);
      }
    });

    test('rejects malformed SyncFrame inputs cleanly', () {
      expect(decodeSyncFrame(Uint8List(0)).failureOrNull?.code, 'EMPTY_FRAME');
      expect(
        decodeSyncFrame(Uint8List.fromList(<int>[0x99])).failureOrNull?.code,
        'UNKNOWN_FRAME_TYPE',
      );

      // HELLO wrong length
      expect(decodeSyncFrame(Uint8List(21)..[0] = 0x10).isErr, isTrue);
      expect(decodeSyncFrame(Uint8List(23)..[0] = 0x10).isErr, isTrue);

      // INVENTORY invalid mode & over threshold
      expect(
        decodeSyncFrame(Uint8List.fromList(<int>[0x11, 0x03])).isErr,
        isTrue,
      );
      final tooManyExact = List<Uint8List>.generate(
        129,
        (i) => _filledBytes(32, i),
      );
      expect(
        encodeSyncFrame(InventoryFrame.exact(tooManyExact)).isErr,
        isTrue,
      );

      // BLOOM bounds: hashCount 0 / 17, filterLen 0 / 8193
      expect(
        encodeSyncFrame(
          InventoryFrame.bloom(
            salt: _filledBytes(16, 1),
            hashCount: 0,
            filterBytes: _filledBytes(16, 1),
          ),
        ).isErr,
        isTrue,
      );
      expect(
        encodeSyncFrame(
          InventoryFrame.bloom(
            salt: _filledBytes(16, 1),
            hashCount: 17,
            filterBytes: _filledBytes(16, 1),
          ),
        ).isErr,
        isTrue,
      );
      expect(
        encodeSyncFrame(
          InventoryFrame.bloom(
            salt: _filledBytes(16, 1),
            hashCount: 7,
            filterBytes: Uint8List(0),
          ),
        ).isErr,
        isTrue,
      );
      expect(
        encodeSyncFrame(
          InventoryFrame.bloom(
            salt: _filledBytes(16, 1),
            hashCount: 7,
            filterBytes: Uint8List(8193),
          ),
        ).isErr,
        isTrue,
      );

      // WANT over 256
      final tooManyWant = List<Uint8List>.generate(
        257,
        (i) => _filledBytes(32, i),
      );
      expect(encodeSyncFrame(WantFrame(tooManyWant)).isErr, isTrue);

      // ENVELOPE payload too short / too large
      expect(encodeSyncFrame(EnvelopeFrame(Uint8List(131))).isErr, isTrue);
      expect(encodeSyncFrame(EnvelopeFrame(Uint8List(16385))).isErr, isTrue);

      // ACK invalid status
      final badAck = Uint8List(34)
        ..[0] = 0x14
        ..[33] = 0x05;
      expect(decodeSyncFrame(badAck).failureOrNull?.code, 'INVALID_ACK_STATUS');

      // DONE with trailing byte
      expect(
        decodeSyncFrame(Uint8List.fromList(<int>[0x15, 0x00])).isErr,
        isTrue,
      );

      // ERROR invalid code
      expect(
        decodeSyncFrame(Uint8List.fromList(<int>[0x16, 0x00])).isErr,
        isTrue,
      );
      expect(
        decodeSyncFrame(Uint8List.fromList(<int>[0x16, 0x06])).isErr,
        isTrue,
      );
    });

    test('PeerSummary equality, copyWith, and redacted toString', () {
      const peer = PeerSummary(
        peerId: 'peer-1',
        sessionIdHex: '0123456789abcdef0123456789abcdef',
        isConnected: true,
        lastSeenEpochMs: 1700000000000,
        envelopesSent: 3,
        envelopesReceived: 5,
        misbehaviorScore: 1,
      );

      final updated = peer.copyWith(envelopesSent: 4);
      expect(updated.envelopesSent, 4);
      expect(updated.envelopesReceived, 5);
      expect(updated, isNot(peer));
      expect(peer.toString(), contains('01234567...'));
      expect(peer.toString(), isNot(contains(peer.sessionIdHex)));
    });
  });
}
