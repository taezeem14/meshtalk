import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/crypto/crypto_service.dart';

void main() {
  Uint8List sampleBytes(int length, int seed) =>
      Uint8List.fromList(List<int>.generate(length, (i) => (i + seed) & 0xff));

  group('Crypto data types never leak raw bytes in toString()', () {
    test('KeyPairBytes defensively copies bytes and redacts toString', () {
      final pub = sampleBytes(32, 11);
      final priv = sampleBytes(64, 77);
      final kp1 = KeyPairBytes(publicKey: pub, privateKey: priv);
      final kp2 = KeyPairBytes(
        publicKey: sampleBytes(32, 11),
        privateKey: sampleBytes(64, 77),
      );

      // Mutating caller buffers must not mutate KeyPairBytes.
      pub[0] ^= 0xff;
      priv[0] ^= 0xff;

      expect(kp1, equals(kp1));
      expect(kp1, equals(kp2));
      expect(kp1.hashCode, equals(kp2.hashCode));
      expect(
        kp1.toString(),
        'KeyPairBytes(publicKey: [REDACTED 32B], privateKey: [REDACTED 64B])',
      );
      expect(kp1.toString(), isNot(contains('77')));
      expect(kp1.toString(), isNot(contains('11')));
    });

    test('IdentityKeyBundle redacts both signing and encryption keypairs', () {
      final signing = KeyPairBytes(
        publicKey: sampleBytes(32, 1),
        privateKey: sampleBytes(64, 2),
      );
      final encryption = KeyPairBytes(
        publicKey: sampleBytes(32, 3),
        privateKey: sampleBytes(32, 4),
      );

      final bundle1 = IdentityKeyBundle(
        signing: signing,
        encryption: encryption,
      );
      final bundle2 = IdentityKeyBundle(
        signing: signing,
        encryption: encryption,
      );

      expect(bundle1, equals(bundle1));
      expect(bundle1, equals(bundle2));
      expect(bundle1.hashCode, equals(bundle2.hashCode));
      expect(
        bundle1.toString(),
        'IdentityKeyBundle('
        'signing: KeyPairBytes(publicKey: [REDACTED 32B], privateKey: [REDACTED 64B]), '
        'encryption: KeyPairBytes(publicKey: [REDACTED 32B], privateKey: [REDACTED 32B]))',
      );
    });

    test('AeadEncrypted redacts nonce and ciphertext in toString', () {
      final a = AeadEncrypted(
        nonce: sampleBytes(24, 9),
        ciphertext: sampleBytes(48, 20),
      );
      final b = AeadEncrypted(
        nonce: sampleBytes(24, 9),
        ciphertext: sampleBytes(48, 20),
      );

      expect(a, equals(a));
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(
        a.toString(),
        'AeadEncrypted(nonce: [REDACTED 24B], ciphertext: [REDACTED 48B])',
      );
    });

    test('SealedPayload redacts ephemeral key, nonce, and ciphertext', () {
      final a = SealedPayload(
        ephemeralPublicKey: sampleBytes(32, 5),
        nonce: sampleBytes(24, 6),
        ciphertext: sampleBytes(64, 7),
      );
      final b = SealedPayload(
        ephemeralPublicKey: sampleBytes(32, 5),
        nonce: sampleBytes(24, 6),
        ciphertext: sampleBytes(64, 7),
      );

      expect(a, equals(a));
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(
        a.toString(),
        'SealedPayload(ephemeralPublicKey: [REDACTED 32B], '
        'nonce: [REDACTED 24B], ciphertext: [REDACTED 64B])',
      );
    });

    test('EncryptedBackupBlob redacts salt, nonce, and ciphertext', () {
      final a = EncryptedBackupBlob(
        version: 1,
        salt: sampleBytes(16, 1),
        nonce: sampleBytes(24, 2),
        ciphertext: sampleBytes(128, 3),
      );
      final b = EncryptedBackupBlob(
        version: 1,
        salt: sampleBytes(16, 1),
        nonce: sampleBytes(24, 2),
        ciphertext: sampleBytes(128, 3),
      );

      expect(a, equals(a));
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(
        a.toString(),
        'EncryptedBackupBlob(version: 1, salt: [REDACTED 16B], '
        'nonce: [REDACTED 24B], ciphertext: [REDACTED 128B])',
      );
    });

    test('CryptoConstants define expected libsodium primitive sizes', () {
      expect(CryptoConstants.ed25519PublicKeyBytes, 32);
      expect(CryptoConstants.ed25519PrivateKeyBytes, 64);
      expect(CryptoConstants.ed25519SignatureBytes, 64);
      expect(CryptoConstants.x25519KeyBytes, 32);
      expect(CryptoConstants.xChaCha20KeyBytes, 32);
      expect(CryptoConstants.xChaCha20NonceBytes, 24);
      expect(CryptoConstants.poly1305MacBytes, 16);
      expect(CryptoConstants.blake2b256Bytes, 32);
      expect(CryptoConstants.recipientTagBytes, 8);
      expect(CryptoConstants.argon2SaltBytes, 16);
      expect(CryptoConstants.safetyNumberDigits, 60);
      expect(CryptoConstants.safetyNumberBlockSize, 5);
    });
  });
}
