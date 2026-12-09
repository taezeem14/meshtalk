import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/crypto/fake_crypto_service.dart';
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
  group('Seeded protocol parser fuzz suite (zero unhandled exceptions)', () {
    test(
      'handles 2,500+ random, boundary, truncated, extended, and bit-flipped inputs',
      () {
        final rng = Random(0xC0FFEE1);
        final crypto = FakeCryptoService(seed: 99);

        // Build valid seed corpora for mutation fuzzing.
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

        void exerciseAllDecoders(Uint8List input) {
          totalCases++;

          final envResult = decodeEnvelope(input);
          if (envResult.isOk) {
            final env = envResult.valueOrNull!;
            expect(encodeEnvelope(env), input);
            // Also ensure validateEnvelope never throws.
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
        }

        // 1. Boundary lengths with random content.
        const boundaryLengths = <int>[
          0,
          1,
          2,
          3,
          4,
          21,
          22,
          33,
          34,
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
          exerciseAllDecoders(_randomBytes(rng, len));
          exerciseAllDecoders(Uint8List(len)); // all-zero
          exerciseAllDecoders(Uint8List.fromList(List<int>.filled(len, 0xFF)));
        }

        // 2. 1,500 purely random inputs (including frame-type prefixed random payloads).
        const framePrefixes = <int>[
          ProtocolConstants.frameHello,
          ProtocolConstants.frameInventory,
          ProtocolConstants.frameWant,
          ProtocolConstants.frameEnvelope,
          ProtocolConstants.frameAck,
          ProtocolConstants.frameDone,
          ProtocolConstants.frameError,
          ProtocolConstants.protocolVersion,
        ];
        for (var i = 0; i < 1500; i++) {
          final len = rng.nextInt(512);
          final buf = _randomBytes(rng, len);
          if (len > 0 && i.isEven) {
            buf[0] = framePrefixes[rng.nextInt(framePrefixes.length)];
          }
          exerciseAllDecoders(buf);
        }

        // 3. Exhaustive truncation, extension, and bit-flip mutations on valid corpora.
        final corpora = <Uint8List>[validEnvelope, validInner, ...validFrames];
        for (final corpus in corpora) {
          // Truncations at every offset (or sampled offsets for long buffers).
          for (var cut = 0; cut < corpus.length; cut++) {
            exerciseAllDecoders(corpus.sublist(0, cut));
          }
          // Extensions with trailing garbage.
          for (var extra = 1; extra <= 8; extra++) {
            final extended = Uint8List(corpus.length + extra)
              ..setRange(0, corpus.length, corpus)
              ..setRange(
                corpus.length,
                corpus.length + extra,
                _randomBytes(rng, extra),
              );
            exerciseAllDecoders(extended);
          }
          // Single-bit flips across every byte position.
          for (var pos = 0; pos < corpus.length; pos++) {
            final mutated = Uint8List.fromList(corpus)
              ..[pos] ^= (1 << rng.nextInt(8));
            exerciseAllDecoders(mutated);
          }
        }

        expect(totalCases, greaterThanOrEqualTo(2500));
      },
    );
  });
}
