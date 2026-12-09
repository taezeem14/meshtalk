import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/crypto/fake_crypto_service.dart';
import 'package:meshtalk/core/crypto/qr_contact_payload.dart';
import 'package:meshtalk/core/utils/result.dart';

void main() {
  late FakeCryptoService crypto;

  setUp(() {
    crypto = FakeCryptoService(seed: 0xABCD1234);
  });

  String b64UrlNoPad(Uint8List bytes) =>
      base64UrlEncode(bytes).replaceAll('=', '');

  group('QrContactPayload round-trip', () {
    test('round-trips English, Urdu, Hindi, and Arabic names', () async {
      final identity = (await crypto.generateIdentity()).valueOrNull!;
      final names = <String>[
        'Alice Smith',
        'A+B & Co.',
        'فاطمہ زہرا', // Urdu
        'प्रिया शर्मा', // Hindi
        'أحمد المنصور', // Arabic
      ];

      for (final name in names) {
        final payload = QrContactPayload(
          signingPublicKey: identity.signing.publicKey,
          encryptionPublicKey: identity.encryption.publicKey,
          displayName: name,
        );
        final uri = payload.toUri();
        expect(uri.startsWith('meshtalk://v1/contact?ed='), isTrue);
        expect(uri.length, lessThanOrEqualTo(QrContactPayload.maxUriLength));

        final parsed = QrContactPayload.parseUri(uri);
        expect(parsed.isOk, isTrue, reason: 'Failed for name: $name');
        expect(parsed.valueOrNull, payload);
        expect(parsed.valueOrNull!.displayName, name);
      }
    });

    test('trims surrounding whitespace on parse', () async {
      final identity = (await crypto.generateIdentity()).valueOrNull!;
      final ed = b64UrlNoPad(identity.signing.publicKey);
      final x = b64UrlNoPad(identity.encryption.publicKey);
      final raw = 'meshtalk://v1/contact?ed=$ed&x=$x&n=%20%20Bob%20%20';

      final parsed = QrContactPayload.parseUri(raw);
      expect(parsed.isOk, isTrue);
      expect(parsed.valueOrNull!.displayName, 'Bob');
    });

    test('yields symmetric safety numbers after QR exchange', () async {
      final alice = (await crypto.generateIdentity()).valueOrNull!;
      final bob = (await crypto.generateIdentity()).valueOrNull!;

      final aliceQr = QrContactPayload(
        signingPublicKey: alice.signing.publicKey,
        encryptionPublicKey: alice.encryption.publicKey,
        displayName: 'Alice',
      ).toUri();
      final bobQr = QrContactPayload(
        signingPublicKey: bob.signing.publicKey,
        encryptionPublicKey: bob.encryption.publicKey,
        displayName: 'Bob',
      ).toUri();

      final parsedBobOnAlice = QrContactPayload.parseUri(bobQr).valueOrNull!;
      final parsedAliceOnBob = QrContactPayload.parseUri(aliceQr).valueOrNull!;

      final safetyAlice = crypto.computeSafetyNumber(
        localIdentityKey: alice.signing.publicKey,
        remoteIdentityKey: parsedBobOnAlice.signingPublicKey,
      );
      final safetyBob = crypto.computeSafetyNumber(
        localIdentityKey: bob.signing.publicKey,
        remoteIdentityKey: parsedAliceOnBob.signingPublicKey,
      );

      expect(safetyAlice, safetyBob);
      expect(safetyAlice.split(' '), hasLength(12));
    });

    test('redacts raw public keys in toString()', () async {
      final identity = (await crypto.generateIdentity()).valueOrNull!;
      final payload = QrContactPayload(
        signingPublicKey: identity.signing.publicKey,
        encryptionPublicKey: identity.encryption.publicKey,
        displayName: 'Alice',
      );
      final rendered = payload.toString();

      expect(rendered, contains('...'));
      expect(
        rendered,
        isNot(contains(b64UrlNoPad(identity.signing.publicKey))),
      );
      expect(
        rendered,
        isNot(contains(b64UrlNoPad(identity.encryption.publicKey))),
      );
      expect(
        rendered,
        isNot(contains(base64Encode(identity.signing.publicKey))),
      );
    });
  });

  group('QrContactPayload strict validation', () {
    late String validEd;
    late String validX;

    setUp(() async {
      final id = (await crypto.generateIdentity()).valueOrNull!;
      validEd = b64UrlNoPad(id.signing.publicKey);
      validX = b64UrlNoPad(id.encryption.publicKey);
    });

    test('rejects empty URI, bad scheme, bad version, and bad path', () {
      expect(QrContactPayload.parseUri('').failureOrNull?.code, 'EMPTY_URI');

      final badScheme = 'https://v1/contact?ed=$validEd&x=$validX&n=Alice';
      expect(
        QrContactPayload.parseUri(badScheme).failureOrNull?.code,
        'INVALID_SCHEME',
      );

      final badVersion = 'meshtalk://v2/contact?ed=$validEd&x=$validX&n=Alice';
      expect(
        QrContactPayload.parseUri(badVersion).failureOrNull?.code,
        'UNSUPPORTED_VERSION',
      );

      final badPath = 'meshtalk://v1/profile?ed=$validEd&x=$validX&n=Alice';
      expect(
        QrContactPayload.parseUri(badPath).failureOrNull?.code,
        'INVALID_PATH',
      );

      final withFragment =
          'meshtalk://v1/contact?ed=$validEd&x=$validX&n=Alice#frag';
      expect(QrContactPayload.parseUri(withFragment).isErr, isTrue);

      final withPort =
          'meshtalk://v1:8080/contact?ed=$validEd&x=$validX&n=Alice';
      expect(QrContactPayload.parseUri(withPort).isErr, isTrue);
    });

    test('rejects missing, padded, wrong-length, or all-zero keys', () {
      final missingEd = 'meshtalk://v1/contact?x=$validX&n=Alice';
      expect(QrContactPayload.parseUri(missingEd).isErr, isTrue);

      final missingX = 'meshtalk://v1/contact?ed=$validEd&n=Alice';
      expect(QrContactPayload.parseUri(missingX).isErr, isTrue);

      final shortKey = b64UrlNoPad(Uint8List(31));
      final longKey = b64UrlNoPad(Uint8List(33));
      final paddedKey = '$validEd=';
      final zeroKey = b64UrlNoPad(Uint8List(32));

      expect(
        QrContactPayload.parseUri(
          'meshtalk://v1/contact?ed=$shortKey&x=$validX&n=Alice',
        ).failureOrNull?.code,
        'INVALID_SIGNING_KEY',
      );
      expect(
        QrContactPayload.parseUri(
          'meshtalk://v1/contact?ed=$longKey&x=$validX&n=Alice',
        ).failureOrNull?.code,
        'INVALID_SIGNING_KEY',
      );
      expect(
        QrContactPayload.parseUri(
          'meshtalk://v1/contact?ed=$paddedKey&x=$validX&n=Alice',
        ).failureOrNull?.code,
        'INVALID_SIGNING_KEY',
      );
      expect(
        QrContactPayload.parseUri(
          'meshtalk://v1/contact?ed=$validEd&x=$zeroKey&n=Alice',
        ).failureOrNull?.code,
        'INVALID_ENCRYPTION_KEY',
      );
    });

    test('rejects control characters, empty names, and oversize inputs', () {
      // Raw newline in URI
      expect(
        QrContactPayload.parseUri(
          'meshtalk://v1/contact?ed=$validEd&x=$validX&n=Alice\nBob',
        ).failureOrNull?.code,
        'CONTROL_CHAR_IN_URI',
      );

      // Percent-encoded control chars (\x00, \x0A, \x1F, \x7F)
      for (final encodedBad in const <String>[
        'Alice%00Bob',
        'Alice%0ABob',
        'Alice%1FBob',
        'Alice%7FBob',
      ]) {
        final result = QrContactPayload.parseUri(
          'meshtalk://v1/contact?ed=$validEd&x=$validX&n=$encodedBad',
        );
        expect(result.isErr, isTrue);
        expect(result.failureOrNull, isA<ValidationFailure>());
        expect(result.failureOrNull?.code, 'CONTROL_CHAR_IN_NAME');
      }

      // Whitespace-only display name
      expect(
        QrContactPayload.parseUri(
          'meshtalk://v1/contact?ed=$validEd&x=$validX&n=%20%20',
        ).failureOrNull?.code,
        'EMPTY_DISPLAY_NAME',
      );

      // Display name > 64 chars
      final tooLongName = 'a' * 65;
      expect(
        QrContactPayload.parseUri(
          'meshtalk://v1/contact?ed=$validEd&x=$validX&n=$tooLongName',
        ).failureOrNull?.code,
        'DISPLAY_NAME_TOO_LONG',
      );

      // Total URI > 512 chars
      final filler = 'a' * 420;
      final oversizedUri =
          'meshtalk://v1/contact?ed=$validEd&x=$validX&n=$filler';
      expect(oversizedUri.length, greaterThan(QrContactPayload.maxUriLength));
      expect(
        QrContactPayload.parseUri(oversizedUri).failureOrNull?.code,
        'URI_TOO_LONG',
      );
    });

    test('rejects duplicate query parameters and invalid percent-encoding', () {
      final dupEd =
          'meshtalk://v1/contact?ed=$validEd&ed=$validEd&x=$validX&n=Alice';
      expect(QrContactPayload.parseUri(dupEd).isErr, isTrue);

      final badPercent = 'meshtalk://v1/contact?ed=$validEd&x=$validX&n=%ZZ';
      expect(QrContactPayload.parseUri(badPercent).isErr, isTrue);
    });
  });
}
