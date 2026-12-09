import 'dart:convert';
import 'dart:typed_data';

import 'package:meshtalk/core/crypto/crypto_service.dart';
import 'package:meshtalk/core/protocol/protocol_constants.dart';
import 'package:meshtalk/core/utils/result.dart';
import 'package:sodium/sodium_sumo.dart';

/// Production libsodium implementation of [CryptoService].
///
/// Uses ONLY audited libsodium primitives (`SodiumSumo`):
/// - Ed25519 (`crypto_sign_keypair`, `crypto_sign_detached`, `crypto_sign_verify_detached`)
/// - X25519 (`crypto_box_keypair`, `crypto_scalarmult`) with all-zero point rejection
/// - XChaCha20-Poly1305-IETF (`crypto_aead_xchacha20poly1305_ietf`)
/// - BLAKE2b-256 (`crypto_generichash`)
/// - Argon2id (`crypto_pwhash`, `ALG_ARGON2ID13`)
/// - OS CSPRNG (`randombytes_buf`)
///
/// Every native [SecureKey] allocated during operations is deterministically
/// zeroized via `dispose()` inside `try`/`finally` blocks.
final class SodiumCryptoService implements CryptoService {
  SodiumCryptoService(
    this._sodium, {
    int? argon2OpsLimit,
    int? argon2MemLimit,
  }) : _argon2OpsLimit = argon2OpsLimit,
       _argon2MemLimit = argon2MemLimit;

  final SodiumSumo _sodium;
  final int? _argon2OpsLimit;
  final int? _argon2MemLimit;

  @override
  Future<Result<KeyPairBytes, CryptoFailure>> generateSigningKeyPair() async {
    try {
      final pair = _sodium.crypto.sign.keyPair();
      try {
        final priv = pair.secretKey.extractBytes();
        return Ok<KeyPairBytes, CryptoFailure>(
          KeyPairBytes(publicKey: pair.publicKey, privateKey: priv),
        );
      } finally {
        pair.dispose();
      }
    } on SodiumException catch (e) {
      return Err<KeyPairBytes, CryptoFailure>(
        CryptoFailure(
          code: 'ED25519_KEYGEN_FAILED',
          message: 'Ed25519 key generation failed: $e',
        ),
      );
    }
  }

  @override
  Future<Result<KeyPairBytes, CryptoFailure>>
  generateEncryptionKeyPair() async {
    try {
      final pair = _sodium.crypto.box.keyPair();
      try {
        final priv = pair.secretKey.extractBytes();
        return Ok<KeyPairBytes, CryptoFailure>(
          KeyPairBytes(publicKey: pair.publicKey, privateKey: priv),
        );
      } finally {
        pair.dispose();
      }
    } on SodiumException catch (e) {
      return Err<KeyPairBytes, CryptoFailure>(
        CryptoFailure(
          code: 'X25519_KEYGEN_FAILED',
          message: 'X25519 key generation failed: $e',
        ),
      );
    }
  }

  @override
  Future<Result<IdentityKeyBundle, CryptoFailure>> generateIdentity() async {
    final signing = await generateSigningKeyPair();
    if (signing case Err<KeyPairBytes, CryptoFailure>(:final failure)) {
      return Err<IdentityKeyBundle, CryptoFailure>(failure);
    }
    final encryption = await generateEncryptionKeyPair();
    if (encryption case Err<KeyPairBytes, CryptoFailure>(:final failure)) {
      return Err<IdentityKeyBundle, CryptoFailure>(failure);
    }
    return Ok<IdentityKeyBundle, CryptoFailure>(
      IdentityKeyBundle(
        signing: signing.valueOrNull!,
        encryption: encryption.valueOrNull!,
      ),
    );
  }

  @override
  Uint8List randomBytes(int length) {
    if (length < 0) {
      throw ArgumentError.value(
        length,
        'length',
        'length must be non-negative.',
      );
    }
    if (length == 0) {
      return Uint8List(0);
    }
    return _sodium.randombytes.buf(length);
  }

  @override
  Uint8List blake2b256(Uint8List data, {Uint8List? key}) {
    if (key == null) {
      return _sodium.crypto.genericHash(
        message: data,
        outLen: CryptoConstants.blake2b256Bytes,
      );
    }
    if (key.length < _sodium.crypto.genericHash.keyBytesMin ||
        key.length > _sodium.crypto.genericHash.keyBytesMax) {
      throw ArgumentError.value(
        key.length,
        'key.length',
        'BLAKE2b key length must be between '
            '${_sodium.crypto.genericHash.keyBytesMin} and '
            '${_sodium.crypto.genericHash.keyBytesMax} bytes.',
      );
    }
    final secureKey = _sodium.secureCopy(key);
    try {
      return _sodium.crypto.genericHash(
        message: data,
        outLen: CryptoConstants.blake2b256Bytes,
        key: secureKey,
      );
    } finally {
      secureKey.dispose();
    }
  }

  @override
  Future<Result<Uint8List, CryptoFailure>> deriveSharedKey({
    required Uint8List localPrivateKey,
    required Uint8List remotePublicKey,
  }) async {
    if (localPrivateKey.length != CryptoConstants.x25519KeyBytes) {
      return const Err<Uint8List, CryptoFailure>(
        CryptoFailure(
          code: 'INVALID_X25519_PRIVATE_KEY',
          message: 'X25519 private key must be 32 bytes.',
        ),
      );
    }
    if (remotePublicKey.length != CryptoConstants.x25519KeyBytes) {
      return const Err<Uint8List, CryptoFailure>(
        CryptoFailure(
          code: 'INVALID_X25519_PUBLIC_KEY',
          message: 'X25519 public key must be 32 bytes.',
        ),
      );
    }

    final secretKey = _sodium.secureCopy(localPrivateKey);
    SecureKey? shared;
    try {
      shared = _sodium.crypto.scalarmult(n: secretKey, p: remotePublicKey);
      final rawShared = shared.extractBytes();
      // Defense-in-depth: reject all-zero shared secret (low-order curve point).
      var orAll = 0;
      for (final byte in rawShared) {
        orAll |= byte;
      }
      if (orAll == 0) {
        return const Err<Uint8List, CryptoFailure>(
          CryptoFailure(
            code: 'LOW_ORDER_POINT',
            message: 'X25519 scalar multiplication produced an all-zero point.',
          ),
        );
      }
      return Ok<Uint8List, CryptoFailure>(rawShared);
    } on SodiumException catch (e) {
      return Err<Uint8List, CryptoFailure>(
        CryptoFailure(
          code: 'X25519_DH_FAILED',
          message: 'X25519 key agreement failed: $e',
        ),
      );
    } finally {
      shared?.dispose();
      secretKey.dispose();
    }
  }

  @override
  Future<Result<AeadEncrypted, CryptoFailure>> aeadEncrypt({
    required Uint8List key,
    required Uint8List nonce,
    required Uint8List plaintext,
    required Uint8List associatedData,
  }) async {
    if (key.length != CryptoConstants.xChaCha20KeyBytes) {
      return const Err<AeadEncrypted, CryptoFailure>(
        CryptoFailure(
          code: 'INVALID_AEAD_KEY',
          message: 'XChaCha20-Poly1305 key must be 32 bytes.',
        ),
      );
    }
    if (nonce.length != CryptoConstants.xChaCha20NonceBytes) {
      return const Err<AeadEncrypted, CryptoFailure>(
        CryptoFailure(
          code: 'INVALID_AEAD_NONCE',
          message: 'XChaCha20-Poly1305 nonce must be 24 bytes.',
        ),
      );
    }

    final secureKey = _sodium.secureCopy(key);
    try {
      final cipher = _sodium.crypto.aeadXChaCha20Poly1305IETF.encrypt(
        message: plaintext,
        nonce: nonce,
        key: secureKey,
        additionalData: associatedData,
      );
      return Ok<AeadEncrypted, CryptoFailure>(
        AeadEncrypted(nonce: nonce, ciphertext: cipher),
      );
    } on SodiumException catch (e) {
      return Err<AeadEncrypted, CryptoFailure>(
        CryptoFailure(
          code: 'AEAD_ENCRYPT_FAILED',
          message: 'XChaCha20-Poly1305 encryption failed: $e',
        ),
      );
    } finally {
      secureKey.dispose();
    }
  }

  @override
  Future<Result<Uint8List, CryptoFailure>> aeadDecrypt({
    required Uint8List key,
    required Uint8List nonce,
    required Uint8List ciphertext,
    required Uint8List associatedData,
  }) async {
    if (key.length != CryptoConstants.xChaCha20KeyBytes) {
      return const Err<Uint8List, CryptoFailure>(
        CryptoFailure(
          code: 'INVALID_AEAD_KEY',
          message: 'XChaCha20-Poly1305 key must be 32 bytes.',
        ),
      );
    }
    if (nonce.length != CryptoConstants.xChaCha20NonceBytes) {
      return const Err<Uint8List, CryptoFailure>(
        CryptoFailure(
          code: 'INVALID_AEAD_NONCE',
          message: 'XChaCha20-Poly1305 nonce must be 24 bytes.',
        ),
      );
    }
    if (ciphertext.length < CryptoConstants.poly1305MacBytes) {
      return const Err<Uint8List, CryptoFailure>(
        CryptoFailure(
          code: 'INVALID_AEAD_CIPHERTEXT',
          message: 'Ciphertext is shorter than the 16-byte Poly1305 tag.',
        ),
      );
    }

    final secureKey = _sodium.secureCopy(key);
    try {
      final plain = _sodium.crypto.aeadXChaCha20Poly1305IETF.decrypt(
        cipherText: ciphertext,
        nonce: nonce,
        key: secureKey,
        additionalData: associatedData,
      );
      return Ok<Uint8List, CryptoFailure>(plain);
    } on SodiumException {
      return const Err<Uint8List, CryptoFailure>(
        CryptoFailure(
          code: 'AEAD_AUTH_FAILED',
          message: 'AEAD decryption or authentication tag verification failed.',
        ),
      );
    } finally {
      secureKey.dispose();
    }
  }

  @override
  Future<Result<Uint8List, CryptoFailure>> sign({
    required Uint8List message,
    required Uint8List privateKey,
  }) async {
    if (privateKey.length != CryptoConstants.ed25519PrivateKeyBytes) {
      return const Err<Uint8List, CryptoFailure>(
        CryptoFailure(
          code: 'INVALID_ED25519_PRIVATE_KEY',
          message: 'Ed25519 private key must be 64 bytes.',
        ),
      );
    }

    final secureKey = _sodium.secureCopy(privateKey);
    try {
      final signature = _sodium.crypto.sign.detached(
        message: message,
        secretKey: secureKey,
      );
      return Ok<Uint8List, CryptoFailure>(signature);
    } on SodiumException catch (e) {
      return Err<Uint8List, CryptoFailure>(
        CryptoFailure(
          code: 'ED25519_SIGN_FAILED',
          message: 'Ed25519 signing failed: $e',
        ),
      );
    } finally {
      secureKey.dispose();
    }
  }

  @override
  Future<Result<bool, CryptoFailure>> verify({
    required Uint8List message,
    required Uint8List signature,
    required Uint8List publicKey,
  }) async {
    if (signature.length != CryptoConstants.ed25519SignatureBytes) {
      return const Err<bool, CryptoFailure>(
        CryptoFailure(
          code: 'INVALID_ED25519_SIGNATURE',
          message: 'Ed25519 signature must be 64 bytes.',
        ),
      );
    }
    if (publicKey.length != CryptoConstants.ed25519PublicKeyBytes) {
      return const Err<bool, CryptoFailure>(
        CryptoFailure(
          code: 'INVALID_ED25519_PUBLIC_KEY',
          message: 'Ed25519 public key must be 32 bytes.',
        ),
      );
    }

    try {
      final ok = _sodium.crypto.sign.verifyDetached(
        signature: signature,
        message: message,
        publicKey: publicKey,
      );
      return Ok<bool, CryptoFailure>(ok);
    } on SodiumException catch (e) {
      return Err<bool, CryptoFailure>(
        CryptoFailure(
          code: 'ED25519_VERIFY_FAILED',
          message: 'Ed25519 verification error: $e',
        ),
      );
    }
  }

  @override
  Future<Result<Uint8List, CryptoFailure>> deriveKeyFromPassphrase({
    required String passphrase,
    required Uint8List salt,
  }) async {
    if (passphrase.isEmpty) {
      return const Err<Uint8List, CryptoFailure>(
        CryptoFailure(
          code: 'EMPTY_PASSPHRASE',
          message: 'Passphrase must not be empty.',
        ),
      );
    }
    if (salt.length != CryptoConstants.argon2SaltBytes) {
      return const Err<Uint8List, CryptoFailure>(
        CryptoFailure(
          code: 'INVALID_ARGON2_SALT',
          message: 'Argon2id salt must be 16 bytes.',
        ),
      );
    }

    final passwordBytes = Int8List.fromList(utf8.encode(passphrase));
    SecureKey? derived;
    try {
      final pwhash = _sodium.crypto.pwhash;
      derived = pwhash(
        outLen: CryptoConstants.xChaCha20KeyBytes,
        password: passwordBytes,
        salt: salt,
        opsLimit: _argon2OpsLimit ?? pwhash.opsLimitModerate,
        memLimit: _argon2MemLimit ?? pwhash.memLimitModerate,
        alg: CryptoPwhashAlgorithm.argon2id13,
      );
      return Ok<Uint8List, CryptoFailure>(derived.extractBytes());
    } on SodiumException catch (e) {
      return Err<Uint8List, CryptoFailure>(
        CryptoFailure(
          code: 'ARGON2ID_FAILED',
          message: 'Argon2id key derivation failed: $e',
        ),
      );
    } finally {
      derived?.dispose();
      passwordBytes.fillRange(0, passwordBytes.length, 0);
    }
  }

  @override
  Uint8List computeRecipientTag({
    required Uint8List recipientX25519PublicKey,
    required int dayNumber,
  }) {
    if (recipientX25519PublicKey.length != CryptoConstants.x25519KeyBytes) {
      throw ArgumentError.value(
        recipientX25519PublicKey.length,
        'recipientX25519PublicKey.length',
        'X25519 public key must be 32 bytes.',
      );
    }
    if (dayNumber < 0) {
      throw ArgumentError.value(
        dayNumber,
        'dayNumber',
        'dayNumber must be non-negative.',
      );
    }
    final domain = ProtocolConstants.domainRecipientTag;
    final input = Uint8List(domain.length + 32 + 8)
      ..setRange(0, domain.length, domain)
      ..setRange(domain.length, domain.length + 32, recipientX25519PublicKey);
    ByteData.sublistView(input).setUint64(domain.length + 32, dayNumber);
    final digest = blake2b256(input);
    return Uint8List.fromList(
      digest.sublist(0, CryptoConstants.recipientTagBytes),
    );
  }

  @override
  String computeSafetyNumber({
    required Uint8List localIdentityKey,
    required Uint8List remoteIdentityKey,
  }) {
    if (localIdentityKey.length != CryptoConstants.ed25519PublicKeyBytes ||
        remoteIdentityKey.length != CryptoConstants.ed25519PublicKeyBytes) {
      throw ArgumentError(
        'Both identity keys must be 32-byte Ed25519 public keys.',
      );
    }

    // Order lexicographically so both parties derive the identical safety number.
    final firstIsLocal =
        _compareBytes(localIdentityKey, remoteIdentityKey) <= 0;
    final first = firstIsLocal ? localIdentityKey : remoteIdentityKey;
    final second = firstIsLocal ? remoteIdentityKey : localIdentityKey;

    final domain = ProtocolConstants.domainSafetyNumber;
    final transcript = Uint8List(domain.length + 64)
      ..setRange(0, domain.length, domain)
      ..setRange(domain.length, domain.length + 32, first)
      ..setRange(domain.length + 32, domain.length + 64, second);

    // Derive 12 independent 5-digit blocks (60 digits total) via iterated BLAKE2b.
    final blocks = <String>[];
    var state = blake2b256(transcript);
    for (var i = 0; i < 12; i++) {
      final chunk = ByteData.sublistView(state).getUint32(0) % 100000;
      blocks.add(chunk.toString().padLeft(5, '0'));
      final nextInput = Uint8List(state.length + 1)
        ..setRange(0, state.length, state)
        ..[state.length] = i;
      state = blake2b256(nextInput);
    }
    return blocks.join(' ');
  }

  static int _compareBytes(Uint8List a, Uint8List b) {
    final len = a.length < b.length ? a.length : b.length;
    for (var i = 0; i < len; i++) {
      if (a[i] != b[i]) {
        return a[i].compareTo(b[i]);
      }
    }
    return a.length.compareTo(b.length);
  }
}
