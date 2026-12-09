import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/crypto/envelope_crypto.dart';
import 'package:meshtalk/core/crypto/fake_crypto_service.dart';
import 'package:meshtalk/core/crypto/qr_contact_payload.dart';
import 'package:meshtalk/core/models/inner_plaintext.dart';
import 'package:meshtalk/core/protocol/protocol_constants.dart';
import 'package:meshtalk/core/utils/clock.dart';
import 'package:meshtalk/core/utils/redacted_logger.dart';

String _bytesToHex(Uint8List bytes) {
  final buffer = StringBuffer();
  for (final byte in bytes) {
    buffer.write(byte.toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}

void main() {
  test(
    'RedactedLogger never leaks private keys, passphrase, or plaintext '
    'across full identity/seal/open/backup/QR lifecycle',
    () async {
      final clock = ManualMeshClock(DateTime.utc(2026, 5, 1, 12));
      final logger = RedactedLogger(clock: clock);
      final crypto = FakeCryptoService(seed: 0xDEAD1337);
      final envelopeCrypto = EnvelopeCrypto(crypto);

      const secretPassphrase = 'UltraSecretMeshBackupPassphrase#99';
      const secretPlaintext = 'Rendezvous at Cedar Gate 04:15 — bring water';

      // 1. Identity generation
      final alice = (await crypto.generateIdentity()).valueOrNull!;
      final bob = (await crypto.generateIdentity()).valueOrNull!;

      // Register all secrets with RedactedLogger
      final privateKeyBuffers = <Uint8List>[
        alice.signing.privateKey,
        alice.encryption.privateKey,
        bob.signing.privateKey,
        bob.encryption.privateKey,
      ]..forEach(logger.registerSensitiveBytes);
      logger
        ..registerSensitiveString(secretPassphrase)
        ..registerSensitiveString(secretPlaintext);

      // Verify model toString() outputs are already inherently safe.
      final aliceSummary = alice.toString();
      expect(
        aliceSummary,
        isNot(contains(_bytesToHex(alice.signing.privateKey))),
      );
      expect(
        aliceSummary,
        isNot(contains(base64Encode(alice.signing.privateKey))),
      );
      expect(
        aliceSummary,
        isNot(contains(base64Encode(alice.encryption.privateKey))),
      );

      logger
        ..info('identity', 'Generated local identity: $alice')
        ..debug('identity', 'Peer identity summary: $bob');

      // 2. QR contact exchange
      final aliceQr = QrContactPayload(
        signingPublicKey: alice.signing.publicKey,
        encryptionPublicKey: alice.encryption.publicKey,
        displayName: 'Alice',
      );
      final aliceQrUri = aliceQr.toUri();
      final parsedQr = QrContactPayload.parseUri(aliceQrUri).valueOrNull!;
      logger
        ..info('qr', 'Created QR contact: $aliceQr')
        ..info('qr', 'Parsed QR contact: $parsedQr')
        ..debug('qr', 'Raw scanned URI: $aliceQrUri');

      // 3. Seal & open envelope
      final nowMs = clock.nowEpochMs();
      final sealed = (await envelopeCrypto.sealMessage(
        senderIdentity: alice,
        recipientX25519PublicKey: bob.encryption.publicKey,
        messageType: InnerMessageType.textMessage,
        body: Uint8List.fromList(utf8.encode(secretPlaintext)),
        createdAtMs: nowMs,
        expiresAtMs: nowMs + ProtocolConstants.defaultTtlMs,
        hopsLeft: ProtocolConstants.defaultMaxHops,
      )).valueOrNull!;

      expect(sealed.toString(), isNot(contains(secretPlaintext)));
      logger.info('crypto', 'Sealed envelope: $sealed');

      final opened = (await envelopeCrypto.openMessage(
        recipientIdentity: bob,
        envelope: sealed,
      )).valueOrNull!;

      expect(opened.bodyAsUtf8, secretPlaintext);
      expect(opened.toString(), isNot(contains(secretPlaintext)));
      logger.info('crypto', 'Opened inner plaintext: $opened');

      // 4. Encrypted backup & restore
      final backupBlob = (await envelopeCrypto.encryptIdentityBackup(
        identity: alice,
        displayName: 'Alice',
        passphrase: secretPassphrase,
      )).valueOrNull!;
      final encodedBackup = envelopeCrypto.encodeBackupBlob(backupBlob);
      final decodedBackup = envelopeCrypto
          .decodeBackupBlob(encodedBackup)
          .valueOrNull!;
      final restored = (await envelopeCrypto.decryptIdentityBackup(
        blob: decodedBackup,
        passphrase: secretPassphrase,
      )).valueOrNull!;

      expect(restored.identity, alice);
      expect(backupBlob.toString(), isNot(contains(secretPassphrase)));
      expect(restored.toString(), isNot(contains(secretPassphrase)));

      logger
        ..info('backup', 'Created backup blob: $backupBlob')
        ..info('backup', 'Restored identity backup: $restored');

      // 5. Simulate accidental developer leaks in log statements (every format)
      for (final secretBytes in privateKeyBuffers) {
        logger
          ..error('leak-test', 'hex=${_bytesToHex(secretBytes)}')
          ..error('leak-test', 'b64=${base64Encode(secretBytes)}')
          ..error('leak-test', 'b64url=${base64UrlEncode(secretBytes)}')
          ..error(
            'leak-test',
            'nopad=${base64UrlEncode(secretBytes).replaceAll('=', '')}',
          );
      }
      logger
        ..warning(
          'leak-test',
          'Attempted backup with passphrase=$secretPassphrase',
        )
        ..warning('leak-test', 'Message body: $secretPlaintext')
        ..debug(
          'leak-test',
          'JSON {"passphrase": "$secretPassphrase", "plaintext": "$secretPlaintext"}',
        );

      // 6. Export entire rolling log buffer and assert zero secret leakage!
      final exportedLogs = logger.exportFormatted();
      expect(exportedLogs, isNotEmpty);
      expect(exportedLogs, contains(RedactedLogger.redactedMarker));

      expect(exportedLogs, isNot(contains(secretPassphrase)));
      expect(exportedLogs, isNot(contains(secretPlaintext)));

      for (final secretBytes in privateKeyBuffers) {
        final hex = _bytesToHex(secretBytes);
        final b64 = base64Encode(secretBytes);
        final b64Url = base64UrlEncode(secretBytes);
        final b64UrlNoPad = b64Url.replaceAll('=', '');

        expect(exportedLogs.toLowerCase(), isNot(contains(hex.toLowerCase())));
        expect(exportedLogs, isNot(contains(b64)));
        expect(exportedLogs, isNot(contains(b64Url)));
        expect(exportedLogs, isNot(contains(b64UrlNoPad)));
      }
    },
  );
}
