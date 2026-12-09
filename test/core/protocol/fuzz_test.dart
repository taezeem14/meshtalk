import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/crypto/envelope_crypto.dart';
import 'package:meshtalk/core/crypto/fake_crypto_service.dart';
import 'package:meshtalk/core/crypto/qr_contact_payload.dart';
import 'package:meshtalk/core/models/envelope.dart';
import 'package:meshtalk/core/models/inner_plaintext.dart';
import 'package:meshtalk/core/models/sync_frame.dart';
import 'package:meshtalk/core/protocol/envelope_codec.dart';
import 'package:meshtalk/core/protocol/inner_plaintext_codec.dart';
import 'package:meshtalk/core/protocol/protocol_constants.dart';
import 'package:meshtalk/core/protocol/sync_frame_codec.dart';

Uint8List _randomBytes(Random rng, int length) {
  final out = Uint8List(length);
  for (var i = 0; i < length; i++) {
    out[i] = rng.nextInt(256);
  }
  return out;
}

void main() {
  group('Seeded protocol, QR & backup parser fuzz suite (>= 10,000 inputs)', () {
    test(
      'handles 10,000+ random, boundary, truncated, extended, and bit-flipped '
      'inputs across all untrusted parsers with zero unhandled exceptions',
      () async {
        final rng = Random(0xC0FFEE6);
        final crypto = FakeCryptoService(seed: 99);
        final envCrypto = EnvelopeCrypto(crypto);

        // Valid seed corpora for mutation fuzzing across all 5 parsers.
        final validEnvelope = encodeEnvelope(
          Envelope(
            msgId: _randomBytes(rng, 32),
            createdAtMs: 1700000000000,
            expiresAtMs: 1700086400000,
            hopsLeft: 5,
            recipientTag: _randomBytes(rng, 8),
            ephemeralPublicKey: _randomBytes(rng, 32),
            nonce: _randomBytes(rng, 24),
            ciphertext: _randomBytes(rng, 96),
          ),
        );

        final validInner = encodeInnerPlaintext(
          InnerPlaintext(
            messageType: InnerMessageType.textMessage,
            senderEd25519PublicKey: _randomBytes(rng, 32),
            senderSignature: _randomBytes(rng, 64),
            replyToMsgId: _randomBytes(rng, 32),
            body: Uint8List.fromList(utf8.encode('Fuzz test message')),
            paddingLength: 16,
          ),
        ).valueOrNull!;

        final identity = (await crypto.generateIdentity()).valueOrNull!;
        final validBackupBlob = envCrypto.encodeBackupBlob(
          (await envCrypto.encryptIdentityBackup(
            identity: identity,
            displayName: 'FuzzUser',
            passphrase: 'correct-horse-battery',
          )).valueOrNull!,
        );

        final validQrUri = QrContactPayload(
          signingPublicKey: identity.signing.publicKey,
          encryptionPublicKey: identity.encryption.publicKey,
          displayName: 'Amina',
        ).toUri();

        final validFrames = <Uint8List>[
          encodeSyncFrame(
            HelloFrame(
              protocolVersion: 0x01,
              sessionId: _randomBytes(rng, 16),
              inventoryCount: 12,
              capabilitiesBitmask: 1,
            ),
          ).valueOrNull!,
          encodeSyncFrame(
            InventoryFrame.exact(<Uint8List>[
              _randomBytes(rng, 32),
              _randomBytes(rng, 32),
            ]),
          ).valueOrNull!,
          encodeSyncFrame(
            InventoryFrame.bloom(
              salt: _randomBytes(rng, 16),
              hashCount: 7,
              filterBytes: _randomBytes(rng, 128),
            ),
          ).valueOrNull!,
          encodeSyncFrame(
            WantFrame(<Uint8List>[_randomBytes(rng, 32)]),
          ).valueOrNull!,
          encodeSyncFrame(EnvelopeFrame(validEnvelope)).valueOrNull!,
          encodeSyncFrame(
            AckFrame(msgId: _randomBytes(rng, 32), status: AckStatus.stored),
          ).valueOrNull!,
          encodeSyncFrame(const DoneFrame()).valueOrNull!,
          encodeSyncFrame(
            const ErrorFrame(SyncErrorCode.malformedFrame),
          ).valueOrNull!,
        ];

        var totalCases = 0;

        void exerciseAllBinaryDecoders(Uint8List input) {
          totalCases++;

          final envResult = decodeEnvelope(input);
          if (envResult.isOk) {
            final env = envResult.valueOrNull!;
            expect(encodeEnvelope(env), input);
            validateEnvelope(
              env,
              nowEpochMs: 1700000001000,
              blake2b256: crypto.blake2b256,
            );
          }

          final innerResult = decodeInnerPlaintext(input);
          if (innerResult.isOk) {
            final reencoded = encodeInnerPlaintext(innerResult.valueOrNull!);
            expect(reencoded.isOk, isTrue);
            expect(reencoded.valueOrNull, input);
          }

          final frameResult = decodeSyncFrame(input);
          if (frameResult.isOk) {
            final reencoded = encodeSyncFrame(frameResult.valueOrNull!);
            expect(reencoded.isOk, isTrue);
            expect(reencoded.valueOrNull, input);
          }

          final backupResult = envCrypto.decodeBackupBlob(input);
          if (backupResult.isOk) {
            final reencoded = envCrypto.encodeBackupBlob(
              backupResult.valueOrNull!,
            );
            expect(reencoded, input);
          }
        }

        // 1. Boundary lengths with random, all-zero, and all-0xFF content.
        const boundaryLengths = <int>[
          0,
          1,
          2,
          3,
          4,
          5,
          21,
          22,
          33,
          34,
          44,
          45,
          60,
          61,
          102,
          103,
          115,
          116,
          131,
          132,
          133,
          2047,
          2048,
          2049,
          2180,
          2181,
          8192,
          8213,
          16384,
          16385,
          17000,
        ];
        for (final len in boundaryLengths) {
          exerciseAllBinaryDecoders(_randomBytes(rng, len));
          exerciseAllBinaryDecoders(Uint8List(len));
          exerciseAllBinaryDecoders(
            Uint8List.fromList(List<int>.filled(len, 0xFF)),
          );
        }

        // 2. 6,000 random binary payloads (with protocol/magic prefixes).
        const framePrefixes = <int>[
          ProtocolConstants.frameHello,
          ProtocolConstants.frameInventory,
          ProtocolConstants.frameWant,
          ProtocolConstants.frameEnvelope,
          ProtocolConstants.frameAck,
          ProtocolConstants.frameDone,
          ProtocolConstants.frameError,
          ProtocolConstants.protocolVersion,
          0x4D, // 'M' for MTBK backup magic
        ];
        for (var i = 0; i < 6000; i++) {
          final len = rng.nextInt(512);
          final buf = _randomBytes(rng, len);
          if (len > 0 && i.isEven) {
            buf[0] = framePrefixes[rng.nextInt(framePrefixes.length)];
          }
          if (len >= 5 && i % 11 == 0) {
            buf[0] = 0x4D;
            buf[1] = 0x54;
            buf[2] = 0x42;
            buf[3] = 0x4B;
            buf[4] = 0x01;
          }
          exerciseAllBinaryDecoders(buf);
        }

        // 3. Exhaustive truncation, extension, and bit-flip mutations on valid corpora.
        final corpora = <Uint8List>[
          validEnvelope,
          validInner,
          validBackupBlob,
          ...validFrames,
        ];
        for (final corpus in corpora) {
          for (var cut = 0; cut < corpus.length; cut++) {
            exerciseAllBinaryDecoders(corpus.sublist(0, cut));
          }
          for (var extra = 1; extra <= 8; extra++) {
            final extended = Uint8List(corpus.length + extra)
              ..setRange(0, corpus.length, corpus)
              ..setRange(
                corpus.length,
                corpus.length + extra,
                _randomBytes(rng, extra),
              );
            exerciseAllBinaryDecoders(extended);
          }
          for (var pos = 0; pos < corpus.length; pos++) {
            final mutated = Uint8List.fromList(corpus)
              ..[pos] ^= (1 << rng.nextInt(8));
            exerciseAllBinaryDecoders(mutated);
          }
        }

        // 4. 3,000+ QR URI parser fuzz inputs (mutations, random strings,
        //    control characters, malformed base64url, oversized fields).
        final staticMaliciousUris = <String>[
          '',
          'meshtalk://',
          'meshtalk://v1/contact',
          'meshtalk://v2/contact?ed=AAAA&x=BBBB&n=X',
          'https://evil.example/v1/contact?ed=AAAA&x=BBBB&n=X',
          'meshtalk://v1/contact?ed=%00&x=%FF&n=%0A',
          'meshtalk://v1/contact?ed=not_base64!!!&x=not_base64!!!&n=A',
          'meshtalk://v1/contact?ed=${'A' * 500}&x=${'B' * 500}&n=${'C' * 500}',
        ];
        for (final raw in staticMaliciousUris) {
          totalCases++;
          final parsed = QrContactPayload.parseUri(raw);
          expect(parsed.isErr, isTrue);
        }

        const alphabet =
            'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_?=&#/:%\u0633\u0928\x00\n';
        for (var i = 0; i < 3000; i++) {
          totalCases++;
          String candidate;
          if (i < 1500) {
            // Mutate the valid QR URI by slicing, inserting, or flipping chars.
            final chars = validQrUri.split('');
            final ops = 1 + rng.nextInt(3);
            for (var k = 0; k < ops && chars.isNotEmpty; k++) {
              final idx = rng.nextInt(chars.length);
              if (rng.nextBool()) {
                chars[idx] = alphabet[rng.nextInt(alphabet.length)];
              } else {
                chars.removeAt(idx);
              }
            }
            candidate = chars.join();
          } else {
            final len = rng.nextInt(200);
            final buf = StringBuffer();
            if (i.isEven) buf.write('meshtalk://v1/contact?');
            for (var j = 0; j < len; j++) {
              buf.write(alphabet[rng.nextInt(alphabet.length)]);
            }
            candidate = buf.toString();
          }
          final res = QrContactPayload.parseUri(candidate);
          if (res.isOk) {
            final payload = res.valueOrNull!;
            final roundTrip = QrContactPayload.parseUri(payload.toUri());
            expect(roundTrip.isOk, isTrue);
          }
        }

        expect(totalCases, greaterThanOrEqualTo(10000));
      },
    );
  });
}
