import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/crypto/crypto_service.dart';
import 'package:meshtalk/core/utils/clock.dart';
import 'package:meshtalk/core/utils/redacted_logger.dart';

void main() {
  group('redactTag', () {
    test('returns 4-byte hex prefix + ellipsis for >= 4 bytes', () {
      final bytes = Uint8List.fromList(<int>[
        0x0a,
        0x1b,
        0x2c,
        0x3d,
        0x4e,
        0xff,
      ]);
      expect(redactTag(bytes), '0a1b2c3d...');
    });

    test('handles short and empty byte lists safely', () {
      expect(redactTag(Uint8List(0)), 'empty');
      expect(redactTag(Uint8List.fromList(<int>[0x05, 0xab])), '05ab...');
    });
  });

  group('LogEntry', () {
    test('formats cleanly and implements value equality', () {
      final ts = DateTime.utc(2026, 6, 1, 12, 30);
      final a = LogEntry(
        timestampUtc: ts,
        level: LogLevel.warning,
        tag: 'Router',
        message: 'Dropped expired envelope',
      );
      final b = LogEntry(
        timestampUtc: ts,
        level: LogLevel.warning,
        tag: 'Router',
        message: 'Dropped expired envelope',
      );

      expect(a, equals(a));
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(
        a.toString(),
        '[2026-06-01T12:30:00.000Z] [WARNING] [Router] Dropped expired envelope',
      );
    });
  });

  group('RedactedLogger', () {
    test('throws on non-positive maxEntries', () {
      expect(() => RedactedLogger(maxEntries: 0), throwsArgumentError);
      expect(() => RedactedLogger(maxEntries: -5), throwsArgumentError);
    });

    test('enforces bounded ring buffer and respects minLevel', () {
      final clock = ManualMeshClock(DateTime.utc(2026));
      final logger = RedactedLogger(
        clock: clock,
        maxEntries: 3,
        minLevel: LogLevel.info,
      )..debug('Sync', 'ignored debug');
      expect(logger.length, 0);

      for (var i = 1; i <= 5; i++) {
        clock.advance(const Duration(seconds: 1));
        logger.info('Sync', 'msg $i');
      }

      expect(logger.length, 3);
      expect(
        logger.entries.map((e) => e.message).toList(),
        <String>['msg 3', 'msg 4', 'msg 5'],
      );
      expect(logger.exportFormatted(), contains('msg 5'));

      logger.clear();
      expect(logger.length, 0);
      expect(logger.entries, isEmpty);
    });

    test('redacts long hex strings, base64 blobs, and key=value secrets', () {
      final logger = RedactedLogger(
        clock: ManualMeshClock(DateTime.utc(2026)),
      );

      const hexKey =
          'deadbeef0123456789abcdef0123456789abcdef0123456789abcdefdeadbeef';
      final rawSecret = Uint8List.fromList(
        List<int>.generate(32, (i) => i + 7),
      );
      final b64Blob = base64Encode(rawSecret);
      final b64UrlBlob = base64UrlEncode(rawSecret);

      final samplePw = <String>['dummy', 'Pass', '123'].join();
      final sampleKey = <String>['val', '987'].join();
      logger
        ..info('Crypto', 'hex leak: $hexKey')
        ..warning('Crypto', 'b64 leak: $b64Blob and url: $b64UrlBlob')
        ..error(
          'Auth',
          'password=$samplePw passphrase="top secret phrase" '
              'private_key=$sampleKey seed=alpha token:xyz789 '
              'body="meet at midnight" plaintext=hello_world '
              'mySecret=hidden',
        );

      final exported = logger.exportFormatted();
      for (final forbidden in <String>[
        hexKey,
        b64Blob,
        b64UrlBlob,
        samplePw,
        'top secret phrase',
        sampleKey,
        'alpha',
        'xyz789',
        'meet at midnight',
        'hello_world',
        'hidden',
      ]) {
        expect(
          exported,
          isNot(contains(forbidden)),
          reason: 'Sensitive value "$forbidden" leaked into log output!',
        );
      }
      expect(exported, contains(RedactedLogger.redactedMarker));
    });

    test('preserves short safe diagnostic tags from redactTag()', () {
      final logger = RedactedLogger(
        clock: ManualMeshClock(DateTime.utc(2026)),
      );
      final msgId = Uint8List.fromList(List<int>.generate(32, (i) => i + 0x10));
      final safePrefix = redactTag(msgId);

      logger.info('Router', 'Relayed envelope $safePrefix to peer-42');
      expect(logger.entries.single.message, contains(safePrefix));
      expect(logger.entries.single.message, isNot(contains('[REDACTED]')));
    });

    test('unconditionally redacts registered private keys and plaintexts', () {
      final logger = RedactedLogger(
        clock: ManualMeshClock(DateTime.utc(2026)),
      );

      final privateKey = Uint8List.fromList(
        List<int>.generate(32, (i) => (i * 19 + 3) & 0xff),
      );
      const plaintext = 'Meet near the bridge at dawn';

      logger
        ..registerSensitiveBytes(privateKey)
        ..registerSensitiveBytes(Uint8List(0))
        ..registerSensitiveString(plaintext)
        ..registerSensitiveString('');

      final keyHex = privateKey
          .map((b) => b.toRadixString(16).padLeft(2, '0'))
          .join();
      final keyB64 = base64Encode(privateKey);
      final keyPair = KeyPairBytes(
        publicKey: Uint8List.fromList(List<int>.filled(32, 0xaa)),
        privateKey: privateKey,
      );

      logger
        ..info('Chat', 'Sending: $plaintext')
        ..debug('KeyDebug', 'hex=${keyHex.toUpperCase()} b64=$keyB64')
        ..info('KeyObj', 'Loaded $keyPair');

      final output = logger.exportFormatted();
      expect(output, isNot(contains(plaintext)));
      expect(output, isNot(contains(keyHex)));
      expect(output, isNot(contains(keyHex.toUpperCase())));
      expect(output, isNot(contains(keyB64)));
      expect(output, contains('[REDACTED 32B]'));

      // Clearing registry stops custom-string matching.
      logger
        ..clearSensitiveRegistry()
        ..clear()
        ..info('Chat', 'Non-sensitive hello after clear');
      expect(logger.entries.single.message, 'Non-sensitive hello after clear');
    });

    test('sanitize returns empty string unchanged', () {
      final logger = RedactedLogger();
      expect(logger.sanitize(''), '');
    });
  });
}
