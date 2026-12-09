import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/crypto/sodium_crypto_service.dart';
import 'package:meshtalk/core/routing/mesh_router.dart';
import 'package:meshtalk/core/sim/in_memory_transport.dart';
import 'package:meshtalk/core/utils/clock.dart';
import 'package:sodium/sodium_sumo.dart';

DynamicLibrary? _tryOpenNativeLibsodium() {
  final candidates = Platform.isLinux
      ? const <String>['libsodium.so.23', 'libsodium.so.26', 'libsodium.so']
      : Platform.isMacOS
      ? const <String>['libsodium.dylib', '/opt/homebrew/lib/libsodium.dylib']
      : Platform.isWindows
      ? const <String>['libsodium.dll']
      : const <String>[];

  for (final name in candidates) {
    try {
      return DynamicLibrary.open(name);
    } on Object {
      // Try next candidate library path.
    }
  }
  return null;
}

Uint8List _hex(String hex) {
  final clean = hex.replaceAll(RegExp(r'\s+'), '');
  final out = Uint8List(clean.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    out[i] = int.parse(clean.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return out;
}

String _toHex(Uint8List bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

void main() {
  final nativeLib = _tryOpenNativeLibsodium();
  final skipReason = nativeLib == null
      ? 'Native libsodium shared library not installed on this host '
            '(runs in full on Linux CI with libsodium-dev and on Android).'
      : null;

  group('SodiumCryptoService (Native libsodium KAT & Tamper Suite)', () {
    late SodiumSumo sodium;
    late SodiumCryptoService crypto;

    setUpAll(() async {
      if (nativeLib != null) {
        sodium = await SodiumSumoInit.init(() => nativeLib);
        crypto = SodiumCryptoService(
          sodium,
          argon2OpsLimit: sodium.crypto.pwhash.opsLimitInteractive,
          argon2MemLimit: sodium.crypto.pwhash.memLimitInteractive,
        );
      }
    });

    test('BLAKE2b-256 Known-Answer Test (empty & "abc" vectors)', () {
      // Official BLAKE2b-256("", 32)
      final emptyDigest = crypto.blake2b256(Uint8List(0));
      expect(
        _toHex(emptyDigest),
        '0e5751c026e543b2e8ab2eb06099daa1d1e5df47778f7787faab45cdf12fe3a8',
      );

      // Official BLAKE2b-256("abc", 32)
      final abcDigest = crypto.blake2b256(Uint8List.fromList('abc'.codeUnits));
      expect(
        _toHex(abcDigest),
        'bddd813c634239723171ef3fee98579b94964e3bb1cb3e427262c8c068d52319',
      );
    }, skip: skipReason);

    test(
      'X25519 Known-Answer Test (RFC 7748 §6.1) + low-order point check',
      () async {
        // RFC 7748 Section 6.1 test vector
        final alicePriv = _hex(
          '77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a',
        );
        final bobPub = _hex(
          'de9edb7d7b7dc1b4d35b61c2ece435373f8343c85b78674dadfc7e146f882b4f',
        );
        const expectedShared =
            '4a5d9d5ba4ce2de1728e3bf480350f25e07e21c947d19e3376f09b3c1e161742';

        final sharedRes = await crypto.deriveSharedKey(
          localPrivateKey: alicePriv,
          remotePublicKey: bobPub,
        );
        expect(sharedRes.isOk, isTrue);
        expect(_toHex(sharedRes.valueOrNull!), expectedShared);

        // All-zero public key (low-order curve point) MUST be rejected!
        final lowOrderRes = await crypto.deriveSharedKey(
          localPrivateKey: alicePriv,
          remotePublicKey: Uint8List(32),
        );
        expect(lowOrderRes.isErr, isTrue);
      },
      skip: skipReason,
    );

    test(
      'Ed25519 Known-Answer Test (RFC 8032 §7.1 Vector 1) + tamper',
      () async {
        final seed = _hex(
          '9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60',
        );
        final expectedPub = _hex(
          'd75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a',
        );
        const expectedSig =
            'e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e06522490155'
            '5fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b';

        final privKey64 = Uint8List(64)
          ..setRange(0, 32, seed)
          ..setRange(32, 64, expectedPub);

        final sigRes = await crypto.sign(
          message: Uint8List(0),
          privateKey: privKey64,
        );
        expect(sigRes.isOk, isTrue);
        expect(_toHex(sigRes.valueOrNull!), expectedSig);

        final verifyOk = await crypto.verify(
          message: Uint8List(0),
          signature: sigRes.valueOrNull!,
          publicKey: expectedPub,
        );
        expect(verifyOk.valueOrNull, isTrue);

        // Flip 1 bit in signature -> MUST fail!
        final badSig = Uint8List.fromList(sigRes.valueOrNull!);
        badSig[0] ^= 0x01;
        final verifyBad = await crypto.verify(
          message: Uint8List(0),
          signature: badSig,
          publicKey: expectedPub,
        );
        expect(verifyBad.valueOrNull, isFalse);
      },
      skip: skipReason,
    );

    test(
      'XChaCha20-Poly1305-IETF round-trip and exhaustive single-bit tamper rejection',
      () async {
        final key = crypto.randomBytes(32);
        final nonce = crypto.randomBytes(24);
        final aad = Uint8List.fromList('meshtalk-v1-aad-header'.codeUnits);
        final plaintext = Uint8List.fromList(
          'Real libsodium E2EE payload for Kashmir offline mesh'.codeUnits,
        );

        final encRes = await crypto.aeadEncrypt(
          key: key,
          nonce: nonce,
          plaintext: plaintext,
          associatedData: aad,
        );
        expect(encRes.isOk, isTrue);
        final ct = encRes.valueOrNull!.ciphertext;

        final decOk = await crypto.aeadDecrypt(
          key: key,
          nonce: nonce,
          ciphertext: ct,
          associatedData: aad,
        );
        expect(decOk.valueOrNull, plaintext);

        // Flip EVERY byte in ciphertext (including Poly1305 tag) -> MUST fail!
        for (var i = 0; i < ct.length; i++) {
          final mutated = Uint8List.fromList(ct);
          mutated[i] ^= 0x80;
          final res = await crypto.aeadDecrypt(
            key: key,
            nonce: nonce,
            ciphertext: mutated,
            associatedData: aad,
          );
          expect(res.isErr, isTrue, reason: 'Bit flip at ct[$i] must fail');
        }

        // Flip 1 bit in AAD -> MUST fail!
        final badAad = Uint8List.fromList(aad);
        badAad[0] ^= 0x01;
        expect(
          (await crypto.aeadDecrypt(
            key: key,
            nonce: nonce,
            ciphertext: ct,
            associatedData: badAad,
          )).isErr,
          isTrue,
        );

        // Flip 1 bit in nonce -> MUST fail!
        final badNonce = Uint8List.fromList(nonce);
        badNonce[0] ^= 0x01;
        expect(
          (await crypto.aeadDecrypt(
            key: key,
            nonce: badNonce,
            ciphertext: ct,
            associatedData: aad,
          )).isErr,
          isTrue,
        );
      },
      skip: skipReason,
    );

    test(
      'Argon2id passphrase derivation is deterministic & salt-sensitive',
      () async {
        final salt1 = crypto.randomBytes(16);
        final salt2 = crypto.randomBytes(16);

        final k1a = await crypto.deriveKeyFromPassphrase(
          passphrase: 'correct-horse-battery-staple',
          salt: salt1,
        );
        final k1b = await crypto.deriveKeyFromPassphrase(
          passphrase: 'correct-horse-battery-staple',
          salt: salt1,
        );
        final k2 = await crypto.deriveKeyFromPassphrase(
          passphrase: 'correct-horse-battery-staple',
          salt: salt2,
        );
        expect(k1a.isOk, isTrue);
        expect(k1a.valueOrNull, k1b.valueOrNull);
        expect(k1a.valueOrNull, isNot(k2.valueOrNull));
      },
      skip: skipReason,
    );

    test(
      'Real libsodium end-to-end MeshRouter 2-phone encrypted chat + receipt',
      () async {
        final clock = ManualMeshClock(DateTime.utc(2026, 6, 15, 10));
        final idA = (await crypto.generateIdentity()).valueOrNull!;
        final idB = (await crypto.generateIdentity()).valueOrNull!;

        final tA = InMemoryMeshTransport(localEndpointId: 'A', clock: clock);
        final tB = InMemoryMeshTransport(localEndpointId: 'B', clock: clock);

        final rA = MeshRouter(
          identity: idA,
          transport: tA,
          crypto: crypto,
          clock: clock,
        );
        final rB = MeshRouter(
          identity: idB,
          transport: tB,
          crypto: crypto,
          clock: clock,
          resolveReceiptTarget: (_) => idA.encryption.publicKey,
        );
        addTearDown(() async {
          await rA.dispose();
          await rB.dispose();
          await tA.dispose();
          await tB.dispose();
        });

        final received = <DeliveredMessage>[];
        final receipts = <VerifiedDeliveryReceipt>[];
        final s1 = rB.deliveredMessages.listen(received.add);
        final s2 = rA.deliveryReceipts.listen(receipts.add);
        addTearDown(() async {
          await s1.cancel();
          await s2.cancel();
        });

        await rA.start();
        await rB.start();

        final sent = await rA.sendTextMessage(
          recipientX25519PublicKey: idB.encryption.publicKey,
          text: 'Real libsodium over MeshRouter!',
        );
        expect(sent.isOk, isTrue);

        InMemoryMeshTransport.pairDirectly(tA, tB);
        for (var i = 0; i < 6; i++) {
          await rA.drainEvents();
          await rB.drainEvents();
          await Future<void>.delayed(Duration.zero);
        }

        expect(received, hasLength(1));
        expect(received.single.body, 'Real libsodium over MeshRouter!');

        // Trigger follow-up sync so B's queued signed delivery receipt returns to A.
        await rB.syncConnectedPeers();
        for (var i = 0; i < 6; i++) {
          await rA.drainEvents();
          await rB.drainEvents();
          await Future<void>.delayed(Duration.zero);
        }

        expect(receipts, hasLength(1));
        expect(receipts.single.ackedMsgIdHex, sent.valueOrNull!.msgIdHex);
      },
      skip: skipReason,
    );
  });
}
