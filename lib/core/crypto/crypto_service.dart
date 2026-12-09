import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:meshtalk/core/utils/result.dart';
import 'package:meta/meta.dart';

const ListEquality<int> _byteEquality = ListEquality<int>();

/// Canonical cryptographic primitive sizes (in bytes) for libsodium operations.
abstract final class CryptoConstants {
  static const int ed25519PublicKeyBytes = 32;

  /// libsodium Ed25519 secret key length (32-byte seed + 32-byte public key).
  static const int ed25519PrivateKeyBytes = 64;

  static const int ed25519SignatureBytes = 64;
  static const int x25519KeyBytes = 32;
  static const int xChaCha20KeyBytes = 32;
  static const int xChaCha20NonceBytes = 24;
  static const int poly1305MacBytes = 16;
  static const int blake2b256Bytes = 32;
  static const int recipientTagBytes = 8;
  static const int argon2SaltBytes = 16;
  static const int safetyNumberDigits = 60;
  static const int safetyNumberBlockSize = 5;
}

/// Immutable raw public/private keypair container whose [toString] never
/// exposes raw key material.
@immutable
final class KeyPairBytes {
  KeyPairBytes({
    required Uint8List publicKey,
    required Uint8List privateKey,
  }) : publicKey = Uint8List.fromList(publicKey),
       privateKey = Uint8List.fromList(privateKey);

  final Uint8List publicKey;
  final Uint8List privateKey;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is KeyPairBytes &&
        _byteEquality.equals(other.publicKey, publicKey) &&
        _byteEquality.equals(other.privateKey, privateKey);
  }

  @override
  int get hashCode => Object.hash(
    _byteEquality.hash(publicKey),
    _byteEquality.hash(privateKey),
  );

  @override
  String toString() =>
      'KeyPairBytes(publicKey: [REDACTED ${publicKey.length}B], '
      'privateKey: [REDACTED ${privateKey.length}B])';
}

/// Complete local device cryptographic identity: an Ed25519 signing keypair
/// and an X25519 encryption keypair.
@immutable
final class IdentityKeyBundle {
  const IdentityKeyBundle({
    required this.signing,
    required this.encryption,
  });

  /// Ed25519 signing keypair.
  final KeyPairBytes signing;

  /// X25519 encryption keypair.
  final KeyPairBytes encryption;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is IdentityKeyBundle &&
        other.signing == signing &&
        other.encryption == encryption;
  }

  @override
  int get hashCode => Object.hash(signing, encryption);

  @override
  String toString() =>
      'IdentityKeyBundle(signing: $signing, encryption: $encryption)';
}

/// Output of an XChaCha20-Poly1305 AEAD encryption operation.
@immutable
final class AeadEncrypted {
  AeadEncrypted({
    required Uint8List nonce,
    required Uint8List ciphertext,
  }) : nonce = Uint8List.fromList(nonce),
       ciphertext = Uint8List.fromList(ciphertext);

  final Uint8List nonce;
  final Uint8List ciphertext;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is AeadEncrypted &&
        _byteEquality.equals(other.nonce, nonce) &&
        _byteEquality.equals(other.ciphertext, ciphertext);
  }

  @override
  int get hashCode => Object.hash(
    _byteEquality.hash(nonce),
    _byteEquality.hash(ciphertext),
  );

  @override
  String toString() =>
      'AeadEncrypted(nonce: [REDACTED ${nonce.length}B], '
      'ciphertext: [REDACTED ${ciphertext.length}B])';
}

/// Sealed-box style encrypted payload carrying an ephemeral X25519 public key,
/// nonce, and authenticated ciphertext.
@immutable
final class SealedPayload {
  SealedPayload({
    required Uint8List ephemeralPublicKey,
    required Uint8List nonce,
    required Uint8List ciphertext,
  }) : ephemeralPublicKey = Uint8List.fromList(ephemeralPublicKey),
       nonce = Uint8List.fromList(nonce),
       ciphertext = Uint8List.fromList(ciphertext);

  final Uint8List ephemeralPublicKey;
  final Uint8List nonce;
  final Uint8List ciphertext;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SealedPayload &&
        _byteEquality.equals(other.ephemeralPublicKey, ephemeralPublicKey) &&
        _byteEquality.equals(other.nonce, nonce) &&
        _byteEquality.equals(other.ciphertext, ciphertext);
  }

  @override
  int get hashCode => Object.hash(
    _byteEquality.hash(ephemeralPublicKey),
    _byteEquality.hash(nonce),
    _byteEquality.hash(ciphertext),
  );

  @override
  String toString() =>
      'SealedPayload('
      'ephemeralPublicKey: [REDACTED ${ephemeralPublicKey.length}B], '
      'nonce: [REDACTED ${nonce.length}B], '
      'ciphertext: [REDACTED ${ciphertext.length}B])';
}

/// Passphrase-encrypted identity backup artifact (Argon2id + XChaCha20-Poly1305).
@immutable
final class EncryptedBackupBlob {
  EncryptedBackupBlob({
    required this.version,
    required Uint8List salt,
    required Uint8List nonce,
    required Uint8List ciphertext,
  }) : salt = Uint8List.fromList(salt),
       nonce = Uint8List.fromList(nonce),
       ciphertext = Uint8List.fromList(ciphertext);

  final int version;
  final Uint8List salt;
  final Uint8List nonce;
  final Uint8List ciphertext;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is EncryptedBackupBlob &&
        other.version == version &&
        _byteEquality.equals(other.salt, salt) &&
        _byteEquality.equals(other.nonce, nonce) &&
        _byteEquality.equals(other.ciphertext, ciphertext);
  }

  @override
  int get hashCode => Object.hash(
    version,
    _byteEquality.hash(salt),
    _byteEquality.hash(nonce),
    _byteEquality.hash(ciphertext),
  );

  @override
  String toString() =>
      'EncryptedBackupBlob('
      'version: $version, '
      'salt: [REDACTED ${salt.length}B], '
      'nonce: [REDACTED ${nonce.length}B], '
      'ciphertext: [REDACTED ${ciphertext.length}B])';
}

/// Pure-Dart cryptographic service contract implemented by libsodium in
/// production and deterministic fakes in tests.
///
/// Allowed primitives ONLY:
/// - Ed25519 (signatures)
/// - X25519 (Diffie-Hellman key agreement)
/// - XChaCha20-Poly1305 (AEAD)
/// - BLAKE2b-256 (hashing / KDF)
/// - Argon2id (passphrase-based key derivation for encrypted backups)
/// - OS CSPRNG via libsodium (`randomBytes`)
abstract interface class CryptoService {
  /// Generates a fresh Ed25519 signing keypair.
  Future<Result<KeyPairBytes, CryptoFailure>> generateSigningKeyPair();

  /// Generates a fresh X25519 encryption keypair.
  Future<Result<KeyPairBytes, CryptoFailure>> generateEncryptionKeyPair();

  /// Generates both an Ed25519 signing keypair and an X25519 encryption keypair.
  Future<Result<IdentityKeyBundle, CryptoFailure>> generateIdentity();

  /// Generates [length] cryptographically secure random bytes.
  Uint8List randomBytes(int length);

  /// Computes a 32-byte BLAKE2b-256 digest of [data], optionally keyed with [key].
  Uint8List blake2b256(Uint8List data, {Uint8List? key});

  /// Derives a 32-byte shared symmetric key via X25519 Diffie-Hellman + BLAKE2b KDF.
  Future<Result<Uint8List, CryptoFailure>> deriveSharedKey({
    required Uint8List localPrivateKey,
    required Uint8List remotePublicKey,
  });

  /// Encrypts [plaintext] using XChaCha20-Poly1305 with [key], 24-byte [nonce],
  /// and [associatedData].
  Future<Result<AeadEncrypted, CryptoFailure>> aeadEncrypt({
    required Uint8List key,
    required Uint8List nonce,
    required Uint8List plaintext,
    required Uint8List associatedData,
  });

  /// Decrypts and authenticates [ciphertext] using XChaCha20-Poly1305.
  /// Returns [CryptoFailure] if authentication fails or inputs are malformed.
  Future<Result<Uint8List, CryptoFailure>> aeadDecrypt({
    required Uint8List key,
    required Uint8List nonce,
    required Uint8List ciphertext,
    required Uint8List associatedData,
  });

  /// Produces a 64-byte detached Ed25519 signature over [message].
  Future<Result<Uint8List, CryptoFailure>> sign({
    required Uint8List message,
    required Uint8List privateKey,
  });

  /// Verifies a 64-byte detached Ed25519 [signature] over [message].
  Future<Result<bool, CryptoFailure>> verify({
    required Uint8List message,
    required Uint8List signature,
    required Uint8List publicKey,
  });

  /// Derives a 32-byte symmetric key from [passphrase] and 16-byte [salt]
  /// using Argon2id (for optional encrypted identity backups).
  Future<Result<Uint8List, CryptoFailure>> deriveKeyFromPassphrase({
    required String passphrase,
    required Uint8List salt,
  });

  /// Computes the 8-byte daily rotating recipient routing tag:
  /// `BLAKE2b(recipientX25519PublicKey || dayNumber)[0..8]`.
  Uint8List computeRecipientTag({
    required Uint8List recipientX25519PublicKey,
    required int dayNumber,
  });

  /// Computes a deterministic 60-digit human-readable safety number formatted as
  /// 12 space-separated 5-digit blocks. Symmetric regardless of key ordering.
  String computeSafetyNumber({
    required Uint8List localIdentityKey,
    required Uint8List remoteIdentityKey,
  });
}
