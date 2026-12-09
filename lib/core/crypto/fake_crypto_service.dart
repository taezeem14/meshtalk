import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:meshtalk/core/crypto/crypto_service.dart';
import 'package:meshtalk/core/protocol/envelope_codec.dart';
import 'package:meshtalk/core/protocol/protocol_constants.dart';
import 'package:meshtalk/core/utils/result.dart';

/// **TEST-ONLY FAKE — DO NOT USE IN PRODUCTION!**
///
/// Deterministic pure-Dart [CryptoService] implementation built solely on
/// SHA-256 and HMAC-SHA256 (`package:crypto`) for Phase 1 unit tests and the
/// in-memory mesh simulator.
///
/// This fake preserves all canonical libsodium byte lengths, DH symmetry,
/// AEAD authentication/tamper rejection, signature verification/tamper
/// rejection, daily recipient tag derivation, and safety number formatting,
/// **but provides ZERO real cryptographic security** (for example, signatures
/// are MAC-based and DH derives from public keys). Production builds MUST use
/// `SodiumCryptoService` backed by libsodium.
final class FakeCryptoService implements CryptoService {
  FakeCryptoService({int seed = 0x5EED1234}) : _seed = seed;

  final int _seed;
  int _prngCounter = 0;

  static final Uint8List _prngDomain = Uint8List.fromList(
    utf8.encode('fake-csprng-v1'),
  );
  static final Uint8List _blakeUnkeyedDomain = Uint8List.fromList(
    utf8.encode('fake-blake2b-unkeyed'),
  );
  static final Uint8List _blakeKeyedDomain = Uint8List.fromList(
    utf8.encode('fake-blake2b-keyed'),
  );
  static final Uint8List _ed25519PubDomain = Uint8List.fromList(
    utf8.encode('fake-ed25519-pub'),
  );
  static final Uint8List _ed25519SigPart1Domain = Uint8List.fromList(
    utf8.encode('fake-ed25519-sig-1'),
  );
  static final Uint8List _ed25519SigPart2Domain = Uint8List.fromList(
    utf8.encode('fake-ed25519-sig-2'),
  );
  static final Uint8List _x25519PubDomain = Uint8List.fromList(
    utf8.encode('fake-x25519-pub'),
  );
  static final Uint8List _x25519DhDomain = Uint8List.fromList(
    utf8.encode('fake-x25519-dh'),
  );
  static final Uint8List _aeadKeystreamDomain = Uint8List.fromList(
    utf8.encode('fake-xchacha20-ks'),
  );
  static final Uint8List _aeadMacDomain = Uint8List.fromList(
    utf8.encode('fake-poly1305-tag'),
  );
  static final Uint8List _argon2Domain = Uint8List.fromList(
    utf8.encode('fake-argon2id-v1'),
  );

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

    final out = Uint8List(length);
    var offset = 0;
    while (offset < length) {
      final counterInput = Uint8List(_prngDomain.length + 16)
        ..setRange(0, _prngDomain.length, _prngDomain);
      ByteData.sublistView(counterInput)
        ..setUint64(_prngDomain.length, _seed)
        ..setUint64(_prngDomain.length + 8, _prngCounter++);
      final block = _sha256(counterInput);
      final remaining = length - offset;
      final copyLen = remaining < block.length ? remaining : block.length;
      out.setRange(offset, offset + copyLen, block);
      offset += copyLen;
    }
    return out;
  }

  @override
  Uint8List blake2b256(Uint8List data, {Uint8List? key}) {
    if (key == null) {
      return _sha256(_concat(<Uint8List>[_blakeUnkeyedDomain, data]));
    }
    return _hmacSha256(key, _concat(<Uint8List>[_blakeKeyedDomain, data]));
  }

  @override
  Future<Result<KeyPairBytes, CryptoFailure>> generateSigningKeyPair() async {
    final seedBytes = randomBytes(32);
    final publicKey = _deriveEd25519PublicKey(seedBytes);
    final privateKey = _concat(<Uint8List>[seedBytes, publicKey]);
    return Ok<KeyPairBytes, CryptoFailure>(
      KeyPairBytes(publicKey: publicKey, privateKey: privateKey),
    );
  }

  @override
  Future<Result<KeyPairBytes, CryptoFailure>>
  generateEncryptionKeyPair() async {
    final privateKey = randomBytes(CryptoConstants.x25519KeyBytes);
    if (_isAllZero(privateKey)) {
      privateKey[0] = 1;
    }
    final publicKey = _deriveX25519PublicKey(privateKey);
    return Ok<KeyPairBytes, CryptoFailure>(
      KeyPairBytes(publicKey: publicKey, privateKey: privateKey),
    );
  }

  @override
  Future<Result<IdentityKeyBundle, CryptoFailure>> generateIdentity() async {
    final signing = await generateSigningKeyPair();
    final encryption = await generateEncryptionKeyPair();
    if (signing case Err<KeyPairBytes, CryptoFailure>(:final failure)) {
      return Err<IdentityKeyBundle, CryptoFailure>(failure);
    }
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
  Future<Result<Uint8List, CryptoFailure>> deriveSharedKey({
    required Uint8List localPrivateKey,
    required Uint8List remotePublicKey,
  }) async {
    if (localPrivateKey.length != CryptoConstants.x25519KeyBytes) {
      return const Err<Uint8List, CryptoFailure>(
        CryptoFailure(
          code: 'INVALID_PRIVATE_KEY',
          message: 'X25519 private key must be 32 bytes.',
        ),
      );
    }
    if (remotePublicKey.length != CryptoConstants.x25519KeyBytes) {
      return const Err<Uint8List, CryptoFailure>(
        CryptoFailure(
          code: 'INVALID_PUBLIC_KEY',
          message: 'X25519 public key must be 32 bytes.',
        ),
      );
    }
    if (_isAllZero(localPrivateKey) || _isAllZero(remotePublicKey)) {
      return const Err<Uint8List, CryptoFailure>(
        CryptoFailure(
          code: 'LOW_ORDER_POINT',
          message: 'Rejected all-zero X25519 key.',
        ),
      );
    }

    final localPublicKey = _deriveX25519PublicKey(localPrivateKey);
    final (first, second) = _sortLexicographically(
      localPublicKey,
      remotePublicKey,
    );
    final shared = _sha256(
      _concat(<Uint8List>[_x25519DhDomain, first, second]),
    );
    return Ok<Uint8List, CryptoFailure>(shared);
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
          message: 'AEAD key must be 32 bytes.',
        ),
      );
    }
    if (nonce.length != CryptoConstants.xChaCha20NonceBytes) {
      return const Err<AeadEncrypted, CryptoFailure>(
        CryptoFailure(
          code: 'INVALID_AEAD_NONCE',
          message: 'AEAD nonce must be 24 bytes.',
        ),
      );
    }

    final body = _xorKeystream(key: key, nonce: nonce, input: plaintext);
    final tag = _computeAeadTag(
      key: key,
      nonce: nonce,
      associatedData: associatedData,
      ciphertextBody: body,
    );
    final combined = _concat(<Uint8List>[body, tag]);
    return Ok<AeadEncrypted, CryptoFailure>(
      AeadEncrypted(nonce: nonce, ciphertext: combined),
    );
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
          message: 'AEAD key must be 32 bytes.',
        ),
      );
    }
    if (nonce.length != CryptoConstants.xChaCha20NonceBytes) {
      return const Err<Uint8List, CryptoFailure>(
        CryptoFailure(
          code: 'INVALID_AEAD_NONCE',
          message: 'AEAD nonce must be 24 bytes.',
        ),
      );
    }
    if (ciphertext.length < CryptoConstants.poly1305MacBytes) {
      return const Err<Uint8List, CryptoFailure>(
        CryptoFailure(
          code: 'CIPHERTEXT_TOO_SHORT',
          message: 'AEAD ciphertext must be at least 16 bytes.',
        ),
      );
    }

    final bodyLen = ciphertext.length - CryptoConstants.poly1305MacBytes;
    final body = ciphertext.sublist(0, bodyLen);
    final receivedTag = ciphertext.sublist(bodyLen);
    final expectedTag = _computeAeadTag(
      key: key,
      nonce: nonce,
      associatedData: associatedData,
      ciphertextBody: body,
    );

    if (!constantTimeEquals(receivedTag, expectedTag)) {
      return const Err<Uint8List, CryptoFailure>(
        CryptoFailure(
          code: 'AEAD_AUTH_FAILED',
          message: 'AEAD authentication tag verification failed.',
        ),
      );
    }

    final plaintext = _xorKeystream(key: key, nonce: nonce, input: body);
    return Ok<Uint8List, CryptoFailure>(plaintext);
  }

  @override
  Future<Result<Uint8List, CryptoFailure>> sign({
    required Uint8List message,
    required Uint8List privateKey,
  }) async {
    if (privateKey.length != CryptoConstants.ed25519PrivateKeyBytes) {
      return const Err<Uint8List, CryptoFailure>(
        CryptoFailure(
          code: 'INVALID_SIGNING_KEY',
          message: 'Ed25519 private key must be 64 bytes.',
        ),
      );
    }

    final seedPart = privateKey.sublist(0, 32);
    final embeddedPublicKey = privateKey.sublist(32, 64);
    final derivedPublicKey = _deriveEd25519PublicKey(seedPart);
    if (!constantTimeEquals(derivedPublicKey, embeddedPublicKey)) {
      return const Err<Uint8List, CryptoFailure>(
        CryptoFailure(
          code: 'CORRUPT_SIGNING_KEY',
          message: 'Ed25519 private key seed/public-key mismatch.',
        ),
      );
    }

    return Ok<Uint8List, CryptoFailure>(
      _computeFakeSignature(publicKey: embeddedPublicKey, message: message),
    );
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
          code: 'INVALID_SIGNATURE_LENGTH',
          message: 'Ed25519 signature must be 64 bytes.',
        ),
      );
    }
    if (publicKey.length != CryptoConstants.ed25519PublicKeyBytes) {
      return const Err<bool, CryptoFailure>(
        CryptoFailure(
          code: 'INVALID_PUBLIC_KEY',
          message: 'Ed25519 public key must be 32 bytes.',
        ),
      );
    }

    final expected = _computeFakeSignature(
      publicKey: publicKey,
      message: message,
    );
    return Ok<bool, CryptoFailure>(constantTimeEquals(signature, expected));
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
          message: 'Passphrase cannot be empty.',
        ),
      );
    }
    if (salt.length != CryptoConstants.argon2SaltBytes) {
      return const Err<Uint8List, CryptoFailure>(
        CryptoFailure(
          code: 'INVALID_SALT_LENGTH',
          message: 'Argon2id salt must be 16 bytes.',
        ),
      );
    }

    final passBytes = Uint8List.fromList(utf8.encode(passphrase));
    var state = _hmacSha256(
      passBytes,
      _concat(<Uint8List>[_argon2Domain, salt]),
    );
    for (var round = 0; round < 32; round++) {
      final roundBytes = Uint8List(4);
      ByteData.sublistView(roundBytes).setUint32(0, round);
      state = _hmacSha256(
        passBytes,
        _concat(<Uint8List>[_argon2Domain, salt, roundBytes, state]),
      );
    }
    return Ok<Uint8List, CryptoFailure>(state);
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
        'recipientX25519PublicKey must be 32 bytes.',
      );
    }
    if (dayNumber < 0) {
      throw ArgumentError.value(
        dayNumber,
        'dayNumber',
        'dayNumber must be non-negative.',
      );
    }

    final dayBytes = Uint8List(8);
    ByteData.sublistView(dayBytes).setUint64(0, dayNumber);

    final digest = blake2b256(
      _concat(<Uint8List>[
        ProtocolConstants.domainRecipientTag,
        recipientX25519PublicKey,
        dayBytes,
      ]),
    );
    return digest.sublist(0, CryptoConstants.recipientTagBytes);
  }

  @override
  String computeSafetyNumber({
    required Uint8List localIdentityKey,
    required Uint8List remoteIdentityKey,
  }) {
    if (localIdentityKey.length != CryptoConstants.ed25519PublicKeyBytes) {
      throw ArgumentError.value(
        localIdentityKey.length,
        'localIdentityKey.length',
        'localIdentityKey must be 32 bytes.',
      );
    }
    if (remoteIdentityKey.length != CryptoConstants.ed25519PublicKeyBytes) {
      throw ArgumentError.value(
        remoteIdentityKey.length,
        'remoteIdentityKey.length',
        'remoteIdentityKey must be 32 bytes.',
      );
    }

    final (first, second) = _sortLexicographically(
      localIdentityKey,
      remoteIdentityKey,
    );

    const blockCount =
        CryptoConstants.safetyNumberDigits ~/
        CryptoConstants.safetyNumberBlockSize;
    final blocks = <String>[];
    for (var i = 0; i < blockCount; i++) {
      final idxBytes = Uint8List(4);
      ByteData.sublistView(idxBytes).setUint32(0, i);
      final digest = blake2b256(
        _concat(<Uint8List>[
          ProtocolConstants.domainSafetyNumber,
          first,
          second,
          idxBytes,
        ]),
      );
      // Extract 40-bit unsigned big-endian integer modulo 100000 -> 5 digits.
      final value =
          (digest[0] << 32) |
          (digest[1] << 24) |
          (digest[2] << 16) |
          (digest[3] << 8) |
          digest[4];
      blocks.add((value % 100000).toString().padLeft(5, '0'));
    }
    return blocks.join(' ');
  }

  Uint8List _deriveEd25519PublicKey(Uint8List seed) =>
      _sha256(_concat(<Uint8List>[_ed25519PubDomain, seed]));

  Uint8List _deriveX25519PublicKey(Uint8List privateKey) =>
      _sha256(_concat(<Uint8List>[_x25519PubDomain, privateKey]));

  Uint8List _computeFakeSignature({
    required Uint8List publicKey,
    required Uint8List message,
  }) {
    final part1 = _hmacSha256(
      publicKey,
      _concat(<Uint8List>[_ed25519SigPart1Domain, message]),
    );
    final part2 = _hmacSha256(
      publicKey,
      _concat(<Uint8List>[_ed25519SigPart2Domain, message]),
    );
    return _concat(<Uint8List>[part1, part2]);
  }

  Uint8List _xorKeystream({
    required Uint8List key,
    required Uint8List nonce,
    required Uint8List input,
  }) {
    final out = Uint8List(input.length);
    var offset = 0;
    var blockIndex = 0;
    while (offset < input.length) {
      final counterBytes = Uint8List(4);
      ByteData.sublistView(counterBytes).setUint32(0, blockIndex++);
      final block = _hmacSha256(
        key,
        _concat(<Uint8List>[_aeadKeystreamDomain, nonce, counterBytes]),
      );
      final remaining = input.length - offset;
      final chunkLen = remaining < block.length ? remaining : block.length;
      for (var i = 0; i < chunkLen; i++) {
        out[offset + i] = input[offset + i] ^ block[i];
      }
      offset += chunkLen;
    }
    return out;
  }

  Uint8List _computeAeadTag({
    required Uint8List key,
    required Uint8List nonce,
    required Uint8List associatedData,
    required Uint8List ciphertextBody,
  }) {
    final aadLenBytes = Uint8List(8);
    ByteData.sublistView(aadLenBytes).setUint64(0, associatedData.length);
    final bodyLenBytes = Uint8List(8);
    ByteData.sublistView(bodyLenBytes).setUint64(0, ciphertextBody.length);

    final fullMac = _hmacSha256(
      key,
      _concat(<Uint8List>[
        _aeadMacDomain,
        nonce,
        aadLenBytes,
        associatedData,
        bodyLenBytes,
        ciphertextBody,
      ]),
    );
    return fullMac.sublist(0, CryptoConstants.poly1305MacBytes);
  }

  static Uint8List _sha256(Uint8List data) =>
      Uint8List.fromList(sha256.convert(data).bytes);

  static Uint8List _hmacSha256(Uint8List key, Uint8List data) =>
      Uint8List.fromList(Hmac(sha256, key).convert(data).bytes);

  static Uint8List _concat(List<Uint8List> parts) {
    var total = 0;
    for (final part in parts) {
      total += part.length;
    }
    final out = Uint8List(total);
    var offset = 0;
    for (final part in parts) {
      out.setRange(offset, offset + part.length, part);
      offset += part.length;
    }
    return out;
  }

  static bool _isAllZero(Uint8List bytes) {
    var acc = 0;
    for (final b in bytes) {
      acc |= b;
    }
    return acc == 0;
  }

  static (Uint8List, Uint8List) _sortLexicographically(
    Uint8List a,
    Uint8List b,
  ) {
    final minLen = a.length < b.length ? a.length : b.length;
    for (var i = 0; i < minLen; i++) {
      if (a[i] != b[i]) {
        return a[i] < b[i] ? (a, b) : (b, a);
      }
    }
    return a.length <= b.length ? (a, b) : (b, a);
  }
}
