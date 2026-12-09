import 'dart:convert';
import 'dart:typed_data';

import 'package:meshtalk/core/crypto/crypto_service.dart';
import 'package:meshtalk/core/models/envelope.dart';
import 'package:meshtalk/core/models/inner_plaintext.dart';
import 'package:meshtalk/core/protocol/envelope_codec.dart';
import 'package:meshtalk/core/protocol/inner_plaintext_codec.dart';
import 'package:meshtalk/core/protocol/protocol_constants.dart';
import 'package:meshtalk/core/utils/result.dart';
import 'package:meta/meta.dart';

/// Domain separator bound into encrypted identity backup AAD.
final Uint8List _backupAadDomain = Uint8List.fromList(
  utf8.encode('meshtalk-v1-backup'),
).asUnmodifiableView();

/// 4-byte ASCII magic header (`MTBK`) for serialized encrypted identity backups.
final Uint8List _backupMagicBytes = Uint8List.fromList(
  utf8.encode('MTBK'),
).asUnmodifiableView();

const int _backupFormatVersion = 1;
const int _minPassphraseLength = 8;
const int _backupPlaintextFixedBytes =
    1 + // version
    CryptoConstants.ed25519PublicKeyBytes + // 32
    CryptoConstants.ed25519PrivateKeyBytes + // 64
    CryptoConstants.x25519KeyBytes + // 32
    CryptoConstants.x25519KeyBytes + // 32
    2; // nameLen (uint16_be)
const int _backupBlobHeaderBytes =
    4 + // magic 'MTBK'
    1 + // version
    CryptoConstants.argon2SaltBytes + // 16
    CryptoConstants.xChaCha20NonceBytes + // 24
    4; // ciphertextLen (uint32_be)
const int _maxBackupBlobBytes = 65536;

/// Decrypted result of restoring a passphrase-encrypted MeshTalk identity backup.
@immutable
final class RestoredIdentityBackup {
  const RestoredIdentityBackup({
    required this.identity,
    required this.displayName,
  });

  final IdentityKeyBundle identity;
  final String displayName;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is RestoredIdentityBackup &&
        other.identity == identity &&
        other.displayName == displayName;
  }

  @override
  int get hashCode => Object.hash(identity, displayName);

  @override
  String toString() =>
      'RestoredIdentityBackup('
      'identity: $identity, '
      'displayNameLength: ${displayName.length})';
}

/// Serializes an [EncryptedBackupBlob] into MeshTalk's canonical binary backup
/// container:
/// `MTBK (4B) || version (1B) || salt (16B) || nonce (24B) || ciphertextLen (4B) || ciphertext`.
Uint8List encodeBackupBlob(EncryptedBackupBlob blob) => _encodeBackupBlob(blob);

/// Strictly parses untrusted binary backup [bytes] into an [EncryptedBackupBlob]
/// without throwing on truncated, oversized, or malformed input.
Result<EncryptedBackupBlob, ProtocolFailure> decodeBackupBlob(
  Uint8List bytes,
) => _decodeBackupBlob(bytes);

/// High-level end-to-end envelope cryptography, daily recipient-tag matching,
/// and passphrase-encrypted identity backup operations (`docs/PROTOCOL.md` §4–5).
final class EnvelopeCrypto {
  const EnvelopeCrypto(this._crypto);

  static const int backupVersion = _backupFormatVersion;
  static const int minPassphraseLength = _minPassphraseLength;

  final CryptoService _crypto;

  /// Seals an authenticated, signed inner payload into an encrypted v1
  /// [Envelope] addressed to [recipientX25519PublicKey].
  Future<Result<Envelope, Failure>> sealMessage({
    required IdentityKeyBundle senderIdentity,
    required Uint8List recipientX25519PublicKey,
    required InnerMessageType messageType,
    required Uint8List body,
    required int createdAtMs,
    required int expiresAtMs,
    required int hopsLeft,
    Uint8List? replyToMsgId,
    int paddingLength = 0,
  }) async {
    final validationFailure = _validateSealInputs(
      senderIdentity: senderIdentity,
      recipientX25519PublicKey: recipientX25519PublicKey,
      body: body,
      createdAtMs: createdAtMs,
      expiresAtMs: expiresAtMs,
      hopsLeft: hopsLeft,
      replyToMsgId: replyToMsgId,
      paddingLength: paddingLength,
    );
    if (validationFailure != null) {
      return Err<Envelope, Failure>(validationFailure);
    }

    final dayNumber = createdAtMs ~/ Duration.millisecondsPerDay;
    final recipientTag = _crypto.computeRecipientTag(
      recipientX25519PublicKey: recipientX25519PublicKey,
      dayNumber: dayNumber,
    );

    final placeholderPayload = InnerPlaintext(
      messageType: messageType,
      senderEd25519PublicKey: senderIdentity.signing.publicKey,
      senderSignature: Uint8List(ProtocolConstants.ed25519SignatureBytes),
      replyToMsgId: replyToMsgId,
      body: body,
      paddingLength: paddingLength,
    );

    final sigInput = computeSignatureInput(
      version: ProtocolConstants.protocolVersion,
      createdAtMs: createdAtMs,
      expiresAtMs: expiresAtMs,
      recipientX25519PublicKey: recipientX25519PublicKey,
      payload: placeholderPayload,
    );

    final sigResult = await _crypto.sign(
      message: sigInput,
      privateKey: senderIdentity.signing.privateKey,
    );
    final Uint8List signature;
    switch (sigResult) {
      case Ok<Uint8List, CryptoFailure>(:final value):
        signature = value;
      case Err<Uint8List, CryptoFailure>(:final failure):
        return Err<Envelope, Failure>(failure);
    }

    final signedPayload = InnerPlaintext(
      messageType: messageType,
      senderEd25519PublicKey: senderIdentity.signing.publicKey,
      senderSignature: signature,
      replyToMsgId: replyToMsgId,
      body: body,
      paddingLength: paddingLength,
    );

    final encodedInnerResult = encodeInnerPlaintext(signedPayload);
    final Uint8List innerBytes;
    switch (encodedInnerResult) {
      case Ok<Uint8List, ProtocolFailure>(:final value):
        innerBytes = value;
      case Err<Uint8List, ProtocolFailure>(:final failure):
        return Err<Envelope, Failure>(failure);
    }

    KeyPairBytes? ephemeralPair;
    Uint8List? sharedSecret;
    Uint8List? aeadKey;
    try {
      final ephemeralResult = await _crypto.generateEncryptionKeyPair();
      switch (ephemeralResult) {
        case Ok<KeyPairBytes, CryptoFailure>(:final value):
          ephemeralPair = value;
        case Err<KeyPairBytes, CryptoFailure>(:final failure):
          return Err<Envelope, Failure>(failure);
      }

      final sharedResult = await _crypto.deriveSharedKey(
        localPrivateKey: ephemeralPair.privateKey,
        remotePublicKey: recipientX25519PublicKey,
      );
      switch (sharedResult) {
        case Ok<Uint8List, CryptoFailure>(:final value):
          sharedSecret = value;
        case Err<Uint8List, CryptoFailure>(:final failure):
          return Err<Envelope, Failure>(failure);
      }

      aeadKey = _deriveEnvelopeAeadKey(
        sharedSecret: sharedSecret,
        ephemeralPublicKey: ephemeralPair.publicKey,
        recipientPublicKey: recipientX25519PublicKey,
      );

      final nonce = _crypto.randomBytes(ProtocolConstants.nonceBytes);
      final aad = computeEnvelopeAad(
        version: ProtocolConstants.protocolVersion,
        createdAtMs: createdAtMs,
        expiresAtMs: expiresAtMs,
        recipientTag: recipientTag,
      );

      final encryptResult = await _crypto.aeadEncrypt(
        key: aeadKey,
        nonce: nonce,
        plaintext: innerBytes,
        associatedData: aad,
      );
      final AeadEncrypted encrypted;
      switch (encryptResult) {
        case Ok<AeadEncrypted, CryptoFailure>(:final value):
          encrypted = value;
        case Err<AeadEncrypted, CryptoFailure>(:final failure):
          return Err<Envelope, Failure>(failure);
      }

      final msgIdInput = computeMsgIdInput(
        version: ProtocolConstants.protocolVersion,
        createdAtMs: createdAtMs,
        expiresAtMs: expiresAtMs,
        recipientTag: recipientTag,
        ephemeralPublicKey: ephemeralPair.publicKey,
        nonce: encrypted.nonce,
        ciphertext: encrypted.ciphertext,
      );
      final msgId = _crypto.blake2b256(msgIdInput);

      return Ok<Envelope, Failure>(
        Envelope(
          msgId: msgId,
          createdAtMs: createdAtMs,
          expiresAtMs: expiresAtMs,
          hopsLeft: hopsLeft,
          recipientTag: recipientTag,
          ephemeralPublicKey: ephemeralPair.publicKey,
          nonce: encrypted.nonce,
          ciphertext: encrypted.ciphertext,
        ),
      );
    } finally {
      if (ephemeralPair != null) {
        _zeroize(ephemeralPair.privateKey);
      }
      if (sharedSecret != null) {
        _zeroize(sharedSecret);
      }
      if (aeadKey != null) {
        _zeroize(aeadKey);
      }
      _zeroize(innerBytes);
    }
  }

  /// Opens an encrypted [envelope] using [recipientIdentity], authenticating
  /// the 25-byte envelope AAD, decoding the inner plaintext, verifying the
  /// sender's Ed25519 signature bound to [recipientIdentity]'s X25519 public
  /// key (preventing surreptitious forwarding), and checking `msgId` integrity.
  Future<Result<InnerPlaintext, Failure>> openMessage({
    required IdentityKeyBundle recipientIdentity,
    required Envelope envelope,
  }) async {
    final validationFailure = _validateOpenInputs(
      recipientIdentity: recipientIdentity,
      envelope: envelope,
    );
    if (validationFailure != null) {
      return Err<InnerPlaintext, Failure>(validationFailure);
    }

    Uint8List? sharedSecret;
    Uint8List? aeadKey;
    Uint8List? decryptedBytes;
    try {
      final sharedResult = await _crypto.deriveSharedKey(
        localPrivateKey: recipientIdentity.encryption.privateKey,
        remotePublicKey: envelope.ephemeralPublicKey,
      );
      switch (sharedResult) {
        case Ok<Uint8List, CryptoFailure>(:final value):
          sharedSecret = value;
        case Err<Uint8List, CryptoFailure>(:final failure):
          return Err<InnerPlaintext, Failure>(failure);
      }

      aeadKey = _deriveEnvelopeAeadKey(
        sharedSecret: sharedSecret,
        ephemeralPublicKey: envelope.ephemeralPublicKey,
        recipientPublicKey: recipientIdentity.encryption.publicKey,
      );

      final aad = computeEnvelopeAad(
        version: envelope.version,
        createdAtMs: envelope.createdAtMs,
        expiresAtMs: envelope.expiresAtMs,
        recipientTag: envelope.recipientTag,
      );

      final decryptResult = await _crypto.aeadDecrypt(
        key: aeadKey,
        nonce: envelope.nonce,
        ciphertext: envelope.ciphertext,
        associatedData: aad,
      );
      switch (decryptResult) {
        case Ok<Uint8List, CryptoFailure>(:final value):
          decryptedBytes = value;
        case Err<Uint8List, CryptoFailure>(:final failure):
          return Err<InnerPlaintext, Failure>(failure);
      }

      final decodedResult = decodeInnerPlaintext(decryptedBytes);
      final InnerPlaintext inner;
      switch (decodedResult) {
        case Ok<InnerPlaintext, ProtocolFailure>(:final value):
          inner = value;
        case Err<InnerPlaintext, ProtocolFailure>(:final failure):
          return Err<InnerPlaintext, Failure>(failure);
      }

      final sigInput = computeSignatureInput(
        version: envelope.version,
        createdAtMs: envelope.createdAtMs,
        expiresAtMs: envelope.expiresAtMs,
        recipientX25519PublicKey: recipientIdentity.encryption.publicKey,
        payload: inner,
      );

      final verifyResult = await _crypto.verify(
        message: sigInput,
        signature: inner.senderSignature,
        publicKey: inner.senderEd25519PublicKey,
      );
      switch (verifyResult) {
        case Ok<bool, CryptoFailure>(value: true):
          break;
        case Ok<bool, CryptoFailure>(value: false):
          return const Err<InnerPlaintext, Failure>(
            CryptoFailure(
              code: 'INVALID_SENDER_SIGNATURE',
              message: 'Inner Ed25519 sender signature verification failed.',
            ),
          );
        case Err<bool, CryptoFailure>(:final failure):
          return Err<InnerPlaintext, Failure>(failure);
      }

      final expectedMsgId = _crypto.blake2b256(
        computeMsgIdInput(
          version: envelope.version,
          createdAtMs: envelope.createdAtMs,
          expiresAtMs: envelope.expiresAtMs,
          recipientTag: envelope.recipientTag,
          ephemeralPublicKey: envelope.ephemeralPublicKey,
          nonce: envelope.nonce,
          ciphertext: envelope.ciphertext,
        ),
      );
      if (!constantTimeEquals(expectedMsgId, envelope.msgId)) {
        return const Err<InnerPlaintext, Failure>(
          ProtocolFailure(
            code: 'MSG_ID_MISMATCH',
            message:
                'Recomputed BLAKE2b-256 msgId does not match header msgId.',
          ),
        );
      }

      return Ok<InnerPlaintext, Failure>(inner);
    } finally {
      if (sharedSecret != null) {
        _zeroize(sharedSecret);
      }
      if (aeadKey != null) {
        _zeroize(aeadKey);
      }
      if (decryptedBytes != null) {
        _zeroize(decryptedBytes);
      }
    }
  }

  /// Checks whether [tag] matches [recipientX25519PublicKey]'s rotating daily
  /// routing tag for `currentDayNumber - 1`, `currentDayNumber`, or
  /// `currentDayNumber + 1` in constant time without short-circuiting.
  bool matchesRecipientTagWindow({
    required Uint8List recipientX25519PublicKey,
    required Uint8List tag,
    required int currentDayNumber,
  }) {
    if (recipientX25519PublicKey.length != CryptoConstants.x25519KeyBytes ||
        tag.length != CryptoConstants.recipientTagBytes ||
        currentDayNumber < 0) {
      return false;
    }

    var matched = 0;
    for (final offset in const <int>[-1, 0, 1]) {
      final candidateDay = currentDayNumber + offset;
      if (candidateDay < 0) {
        continue;
      }
      final expectedTag = _crypto.computeRecipientTag(
        recipientX25519PublicKey: recipientX25519PublicKey,
        dayNumber: candidateDay,
      );
      if (constantTimeEquals(expectedTag, tag)) {
        matched |= 1;
      }
    }
    return matched != 0;
  }

  /// Encrypts [identity] and [displayName] into a passphrase-protected
  /// [EncryptedBackupBlob] using Argon2id + XChaCha20-Poly1305.
  Future<Result<EncryptedBackupBlob, Failure>> encryptIdentityBackup({
    required IdentityKeyBundle identity,
    required String displayName,
    required String passphrase,
  }) async {
    if (passphrase.length < _minPassphraseLength) {
      return const Err<EncryptedBackupBlob, Failure>(
        ValidationFailure(
          code: 'PASSPHRASE_TOO_SHORT',
          message:
              'Backup passphrase must be at least $_minPassphraseLength characters.',
        ),
      );
    }
    final identityValidation = _validateIdentityBundle(identity);
    if (identityValidation != null) {
      return Err<EncryptedBackupBlob, Failure>(identityValidation);
    }

    final utf8Name = Uint8List.fromList(utf8.encode(displayName));
    if (utf8Name.length > 0xFFFF) {
      return const Err<EncryptedBackupBlob, Failure>(
        ValidationFailure(
          code: 'DISPLAY_NAME_TOO_LONG',
          message: 'Display name exceeds maximum backup encoding length.',
        ),
      );
    }

    final salt = _crypto.randomBytes(CryptoConstants.argon2SaltBytes);
    final nonce = _crypto.randomBytes(CryptoConstants.xChaCha20NonceBytes);

    Uint8List? derivedKey;
    final plaintext = Uint8List(_backupPlaintextFixedBytes + utf8Name.length);
    try {
      final keyResult = await _crypto.deriveKeyFromPassphrase(
        passphrase: passphrase,
        salt: salt,
      );
      switch (keyResult) {
        case Ok<Uint8List, CryptoFailure>(:final value):
          derivedKey = value;
        case Err<Uint8List, CryptoFailure>(:final failure):
          return Err<EncryptedBackupBlob, Failure>(failure);
      }

      var offset = 0;
      plaintext[offset++] = _backupFormatVersion;
      plaintext.setRange(
        offset,
        offset + CryptoConstants.ed25519PublicKeyBytes,
        identity.signing.publicKey,
      );
      offset += CryptoConstants.ed25519PublicKeyBytes;

      plaintext.setRange(
        offset,
        offset + CryptoConstants.ed25519PrivateKeyBytes,
        identity.signing.privateKey,
      );
      offset += CryptoConstants.ed25519PrivateKeyBytes;

      plaintext.setRange(
        offset,
        offset + CryptoConstants.x25519KeyBytes,
        identity.encryption.publicKey,
      );
      offset += CryptoConstants.x25519KeyBytes;

      plaintext.setRange(
        offset,
        offset + CryptoConstants.x25519KeyBytes,
        identity.encryption.privateKey,
      );
      offset += CryptoConstants.x25519KeyBytes;

      ByteData.sublistView(plaintext).setUint16(offset, utf8Name.length);
      offset += 2;
      plaintext.setRange(offset, offset + utf8Name.length, utf8Name);

      final aad = _computeBackupAad(version: _backupFormatVersion, salt: salt);
      final encryptResult = await _crypto.aeadEncrypt(
        key: derivedKey,
        nonce: nonce,
        plaintext: plaintext,
        associatedData: aad,
      );
      switch (encryptResult) {
        case Ok<AeadEncrypted, CryptoFailure>(:final value):
          return Ok<EncryptedBackupBlob, Failure>(
            EncryptedBackupBlob(
              version: _backupFormatVersion,
              salt: salt,
              nonce: value.nonce,
              ciphertext: value.ciphertext,
            ),
          );
        case Err<AeadEncrypted, CryptoFailure>(:final failure):
          return Err<EncryptedBackupBlob, Failure>(failure);
      }
    } finally {
      if (derivedKey != null) {
        _zeroize(derivedKey);
      }
      _zeroize(plaintext);
    }
  }

  /// Decrypts a passphrase-protected [EncryptedBackupBlob] and restores the
  /// embedded [IdentityKeyBundle] and display name.
  Future<Result<RestoredIdentityBackup, Failure>> decryptIdentityBackup({
    required EncryptedBackupBlob blob,
    required String passphrase,
  }) async {
    if (passphrase.isEmpty) {
      return const Err<RestoredIdentityBackup, Failure>(
        ValidationFailure(
          code: 'EMPTY_PASSPHRASE',
          message: 'Backup passphrase cannot be empty.',
        ),
      );
    }
    if (blob.version != _backupFormatVersion) {
      return Err<RestoredIdentityBackup, Failure>(
        ProtocolFailure(
          code: 'UNSUPPORTED_BACKUP_VERSION',
          message: 'Unsupported identity backup version: ${blob.version}.',
        ),
      );
    }
    if (blob.salt.length != CryptoConstants.argon2SaltBytes) {
      return const Err<RestoredIdentityBackup, Failure>(
        ProtocolFailure(
          code: 'INVALID_BACKUP_SALT',
          message: 'Identity backup salt must be 16 bytes.',
        ),
      );
    }
    if (blob.nonce.length != CryptoConstants.xChaCha20NonceBytes) {
      return const Err<RestoredIdentityBackup, Failure>(
        ProtocolFailure(
          code: 'INVALID_BACKUP_NONCE',
          message: 'Identity backup nonce must be 24 bytes.',
        ),
      );
    }
    if (blob.ciphertext.length < CryptoConstants.poly1305MacBytes) {
      return const Err<RestoredIdentityBackup, Failure>(
        ProtocolFailure(
          code: 'INVALID_BACKUP_CIPHERTEXT',
          message: 'Identity backup ciphertext is shorter than the AEAD tag.',
        ),
      );
    }

    Uint8List? derivedKey;
    Uint8List? plaintext;
    try {
      final keyResult = await _crypto.deriveKeyFromPassphrase(
        passphrase: passphrase,
        salt: blob.salt,
      );
      switch (keyResult) {
        case Ok<Uint8List, CryptoFailure>(:final value):
          derivedKey = value;
        case Err<Uint8List, CryptoFailure>(:final failure):
          return Err<RestoredIdentityBackup, Failure>(failure);
      }

      final aad = _computeBackupAad(version: blob.version, salt: blob.salt);
      final decryptResult = await _crypto.aeadDecrypt(
        key: derivedKey,
        nonce: blob.nonce,
        ciphertext: blob.ciphertext,
        associatedData: aad,
      );
      switch (decryptResult) {
        case Ok<Uint8List, CryptoFailure>(:final value):
          plaintext = value;
        case Err<Uint8List, CryptoFailure>(:final failure):
          return Err<RestoredIdentityBackup, Failure>(failure);
      }

      if (plaintext.length < _backupPlaintextFixedBytes) {
        return const Err<RestoredIdentityBackup, Failure>(
          ProtocolFailure(
            code: 'CORRUPT_BACKUP_PAYLOAD',
            message: 'Decrypted backup payload is truncated.',
          ),
        );
      }

      var offset = 0;
      final innerVersion = plaintext[offset++];
      if (innerVersion != blob.version) {
        return const Err<RestoredIdentityBackup, Failure>(
          ProtocolFailure(
            code: 'BACKUP_VERSION_MISMATCH',
            message: 'Inner backup payload version does not match blob header.',
          ),
        );
      }

      final ed25519Pub = plaintext.sublist(
        offset,
        offset + CryptoConstants.ed25519PublicKeyBytes,
      );
      offset += CryptoConstants.ed25519PublicKeyBytes;

      final ed25519Priv = plaintext.sublist(
        offset,
        offset + CryptoConstants.ed25519PrivateKeyBytes,
      );
      offset += CryptoConstants.ed25519PrivateKeyBytes;

      final x25519Pub = plaintext.sublist(
        offset,
        offset + CryptoConstants.x25519KeyBytes,
      );
      offset += CryptoConstants.x25519KeyBytes;

      final x25519Priv = plaintext.sublist(
        offset,
        offset + CryptoConstants.x25519KeyBytes,
      );
      offset += CryptoConstants.x25519KeyBytes;

      final nameLen = ByteData.sublistView(plaintext).getUint16(offset);
      offset += 2;
      if (offset + nameLen != plaintext.length) {
        return const Err<RestoredIdentityBackup, Failure>(
          ProtocolFailure(
            code: 'CORRUPT_BACKUP_PAYLOAD',
            message: 'Decrypted backup display name length mismatch.',
          ),
        );
      }

      final String displayName;
      try {
        displayName = utf8.decode(plaintext.sublist(offset, offset + nameLen));
      } on FormatException {
        return const Err<RestoredIdentityBackup, Failure>(
          ProtocolFailure(
            code: 'INVALID_BACKUP_UTF8',
            message: 'Decrypted backup display name is not valid UTF-8.',
          ),
        );
      }

      return Ok<RestoredIdentityBackup, Failure>(
        RestoredIdentityBackup(
          identity: IdentityKeyBundle(
            signing: KeyPairBytes(
              publicKey: ed25519Pub,
              privateKey: ed25519Priv,
            ),
            encryption: KeyPairBytes(
              publicKey: x25519Pub,
              privateKey: x25519Priv,
            ),
          ),
          displayName: displayName,
        ),
      );
    } finally {
      if (derivedKey != null) {
        _zeroize(derivedKey);
      }
      if (plaintext != null) {
        _zeroize(plaintext);
      }
    }
  }

  /// Serializes [blob] into MeshTalk's binary backup format (`MTBK`).
  Uint8List encodeBackupBlob(EncryptedBackupBlob blob) =>
      _encodeBackupBlob(blob);

  /// Strictly parses untrusted binary backup [bytes] into an
  /// [EncryptedBackupBlob].
  Result<EncryptedBackupBlob, ProtocolFailure> decodeBackupBlob(
    Uint8List bytes,
  ) => _decodeBackupBlob(bytes);

  Uint8List _deriveEnvelopeAeadKey({
    required Uint8List sharedSecret,
    required Uint8List ephemeralPublicKey,
    required Uint8List recipientPublicKey,
  }) {
    final domain = ProtocolConstants.domainAead;
    final kdfInput = Uint8List(
      domain.length +
          ProtocolConstants.ephemeralPublicKeyBytes +
          CryptoConstants.x25519KeyBytes,
    );
    var offset = 0;
    kdfInput.setRange(offset, offset + domain.length, domain);
    offset += domain.length;
    kdfInput.setRange(
      offset,
      offset + ephemeralPublicKey.length,
      ephemeralPublicKey,
    );
    offset += ephemeralPublicKey.length;
    kdfInput.setRange(
      offset,
      offset + recipientPublicKey.length,
      recipientPublicKey,
    );
    return _crypto.blake2b256(kdfInput, key: sharedSecret);
  }

  static Uint8List _computeBackupAad({
    required int version,
    required Uint8List salt,
  }) {
    final totalLength = _backupAadDomain.length + 1 + salt.length;
    return Uint8List(totalLength)
      ..setRange(0, _backupAadDomain.length, _backupAadDomain)
      ..[_backupAadDomain.length] = version
      ..setRange(_backupAadDomain.length + 1, totalLength, salt);
  }

  static Failure? _validateIdentityBundle(IdentityKeyBundle identity) {
    if (identity.signing.publicKey.length !=
        CryptoConstants.ed25519PublicKeyBytes) {
      return const ValidationFailure(
        code: 'INVALID_SIGNING_PUBLIC_KEY',
        message: 'Ed25519 signing public key must be 32 bytes.',
      );
    }
    if (identity.signing.privateKey.length !=
        CryptoConstants.ed25519PrivateKeyBytes) {
      return const ValidationFailure(
        code: 'INVALID_SIGNING_PRIVATE_KEY',
        message: 'Ed25519 signing private key must be 64 bytes.',
      );
    }
    if (identity.encryption.publicKey.length !=
        CryptoConstants.x25519KeyBytes) {
      return const ValidationFailure(
        code: 'INVALID_ENCRYPTION_PUBLIC_KEY',
        message: 'X25519 encryption public key must be 32 bytes.',
      );
    }
    if (identity.encryption.privateKey.length !=
        CryptoConstants.x25519KeyBytes) {
      return const ValidationFailure(
        code: 'INVALID_ENCRYPTION_PRIVATE_KEY',
        message: 'X25519 encryption private key must be 32 bytes.',
      );
    }
    return null;
  }

  static Failure? _validateSealInputs({
    required IdentityKeyBundle senderIdentity,
    required Uint8List recipientX25519PublicKey,
    required Uint8List body,
    required int createdAtMs,
    required int expiresAtMs,
    required int hopsLeft,
    required Uint8List? replyToMsgId,
    required int paddingLength,
  }) {
    final identityError = _validateIdentityBundle(senderIdentity);
    if (identityError != null) {
      return identityError;
    }
    if (recipientX25519PublicKey.length != CryptoConstants.x25519KeyBytes) {
      return const ValidationFailure(
        code: 'INVALID_RECIPIENT_KEY',
        message: 'Recipient X25519 public key must be 32 bytes.',
      );
    }
    if (createdAtMs < 0 || expiresAtMs < 0) {
      return const ValidationFailure(
        code: 'INVALID_TIMESTAMP',
        message: 'Envelope timestamps must be non-negative.',
      );
    }
    if (expiresAtMs <= createdAtMs) {
      return const ValidationFailure(
        code: 'INVALID_EXPIRY',
        message:
            'Envelope expiresAtMs must be strictly greater than createdAtMs.',
      );
    }
    if (expiresAtMs - createdAtMs > ProtocolConstants.maxTtlMs) {
      return const ValidationFailure(
        code: 'TTL_EXCEEDED',
        message: 'Envelope TTL exceeds maximum allowed 72 hours.',
      );
    }
    if (hopsLeft < 0 || hopsLeft > ProtocolConstants.defaultMaxHops) {
      return const ValidationFailure(
        code: 'HOPS_EXCEEDED',
        message: 'Envelope hopsLeft is outside the allowed range.',
      );
    }
    if (replyToMsgId != null &&
        replyToMsgId.length != ProtocolConstants.msgIdBytes) {
      return const ValidationFailure(
        code: 'INVALID_REPLY_TO_LENGTH',
        message: 'replyToMsgId must be 32 bytes when provided.',
      );
    }
    if (paddingLength < 0 || paddingLength > 0xFFFF) {
      return const ValidationFailure(
        code: 'INVALID_PADDING_LENGTH',
        message: 'paddingLength must fit in uint16.',
      );
    }
    if (body.length > ProtocolConstants.maxPlaintextBytes) {
      return const ProtocolFailure(
        code: 'INNER_PLAINTEXT_TOO_LARGE',
        message: 'Message body exceeds maximum inner plaintext limit.',
      );
    }
    return null;
  }

  static Failure? _validateOpenInputs({
    required IdentityKeyBundle recipientIdentity,
    required Envelope envelope,
  }) {
    if (recipientIdentity.encryption.publicKey.length !=
            CryptoConstants.x25519KeyBytes ||
        recipientIdentity.encryption.privateKey.length !=
            CryptoConstants.x25519KeyBytes) {
      return const ValidationFailure(
        code: 'INVALID_RECIPIENT_IDENTITY',
        message: 'Recipient X25519 identity keypair must be 32-byte keys.',
      );
    }
    if (envelope.version != ProtocolConstants.protocolVersion) {
      return Err<InnerPlaintext, Failure>(
        ProtocolFailure(
          code: 'UNSUPPORTED_VERSION',
          message:
              'Unsupported envelope protocol version: ${envelope.version}.',
        ),
      ).failure;
    }
    if (envelope.msgId.length != ProtocolConstants.msgIdBytes) {
      return const ProtocolFailure(
        code: 'INVALID_MSG_ID_LENGTH',
        message: 'Envelope msgId must be 32 bytes.',
      );
    }
    if (envelope.createdAtMs < 0 || envelope.expiresAtMs < 0) {
      return const ProtocolFailure(
        code: 'INVALID_TIMESTAMP',
        message: 'Envelope timestamps must be non-negative.',
      );
    }
    if (envelope.expiresAtMs <= envelope.createdAtMs) {
      return const ProtocolFailure(
        code: 'INVALID_EXPIRY',
        message: 'Envelope expiresAt must be strictly greater than createdAt.',
      );
    }
    if (envelope.recipientTag.length != ProtocolConstants.recipientTagBytes) {
      return const ProtocolFailure(
        code: 'INVALID_RECIPIENT_TAG_LENGTH',
        message: 'Envelope recipientTag must be 8 bytes.',
      );
    }
    if (envelope.ephemeralPublicKey.length !=
        ProtocolConstants.ephemeralPublicKeyBytes) {
      return const ProtocolFailure(
        code: 'INVALID_EPHEMERAL_KEY_LENGTH',
        message: 'Envelope ephemeralPublicKey must be 32 bytes.',
      );
    }
    if (envelope.nonce.length != ProtocolConstants.nonceBytes) {
      return const ProtocolFailure(
        code: 'INVALID_NONCE_LENGTH',
        message: 'Envelope nonce must be 24 bytes.',
      );
    }
    if (envelope.ciphertext.length < ProtocolConstants.aeadTagBytes ||
        envelope.ciphertext.length > ProtocolConstants.maxCiphertextBytes) {
      return const ProtocolFailure(
        code: 'INVALID_CIPHERTEXT_LENGTH',
        message: 'Envelope ciphertext length is outside allowed bounds.',
      );
    }
    return null;
  }

  static void _zeroize(Uint8List bytes) {
    bytes.fillRange(0, bytes.length, 0);
  }
}

Uint8List _encodeBackupBlob(EncryptedBackupBlob blob) {
  if (blob.version < 0 || blob.version > 0xFF) {
    throw ArgumentError.value(
      blob.version,
      'blob.version',
      'version must fit in uint8 (0..255).',
    );
  }
  if (blob.salt.length != CryptoConstants.argon2SaltBytes) {
    throw ArgumentError.value(
      blob.salt.length,
      'blob.salt.length',
      'salt must be ${CryptoConstants.argon2SaltBytes} bytes.',
    );
  }
  if (blob.nonce.length != CryptoConstants.xChaCha20NonceBytes) {
    throw ArgumentError.value(
      blob.nonce.length,
      'blob.nonce.length',
      'nonce must be ${CryptoConstants.xChaCha20NonceBytes} bytes.',
    );
  }
  if (blob.ciphertext.length < CryptoConstants.poly1305MacBytes) {
    throw ArgumentError.value(
      blob.ciphertext.length,
      'blob.ciphertext.length',
      'ciphertext must be at least ${CryptoConstants.poly1305MacBytes} bytes.',
    );
  }
  final totalLen = _backupBlobHeaderBytes + blob.ciphertext.length;
  if (totalLen > _maxBackupBlobBytes) {
    throw ArgumentError.value(
      totalLen,
      'blob',
      'Encoded backup blob exceeds maximum allowed $_maxBackupBlobBytes bytes.',
    );
  }

  final out = Uint8List(totalLen);
  var offset = 0;
  out.setRange(offset, offset + _backupMagicBytes.length, _backupMagicBytes);
  offset += _backupMagicBytes.length;

  out[offset++] = blob.version;

  out.setRange(offset, offset + CryptoConstants.argon2SaltBytes, blob.salt);
  offset += CryptoConstants.argon2SaltBytes;

  out.setRange(
    offset,
    offset + CryptoConstants.xChaCha20NonceBytes,
    blob.nonce,
  );
  offset += CryptoConstants.xChaCha20NonceBytes;

  ByteData.sublistView(out).setUint32(offset, blob.ciphertext.length);
  offset += 4;

  out.setRange(offset, totalLen, blob.ciphertext);
  return out;
}

Result<EncryptedBackupBlob, ProtocolFailure> _decodeBackupBlob(
  Uint8List bytes,
) {
  const minBytes = _backupBlobHeaderBytes + CryptoConstants.poly1305MacBytes;
  if (bytes.length < minBytes) {
    return Err<EncryptedBackupBlob, ProtocolFailure>(
      ProtocolFailure(
        code: 'BACKUP_TOO_SHORT',
        message:
            'Backup blob is ${bytes.length} bytes; minimum is $minBytes bytes.',
      ),
    );
  }
  if (bytes.length > _maxBackupBlobBytes) {
    return Err<EncryptedBackupBlob, ProtocolFailure>(
      ProtocolFailure(
        code: 'BACKUP_TOO_LARGE',
        message:
            'Backup blob is ${bytes.length} bytes; maximum is '
            '$_maxBackupBlobBytes bytes.',
      ),
    );
  }

  for (var i = 0; i < _backupMagicBytes.length; i++) {
    if (bytes[i] != _backupMagicBytes[i]) {
      return const Err<EncryptedBackupBlob, ProtocolFailure>(
        ProtocolFailure(
          code: 'INVALID_BACKUP_MAGIC',
          message: 'Backup blob does not start with MTBK magic header.',
        ),
      );
    }
  }

  var offset = _backupMagicBytes.length;
  final version = bytes[offset++];
  if (version != _backupFormatVersion) {
    return Err<EncryptedBackupBlob, ProtocolFailure>(
      ProtocolFailure(
        code: 'UNSUPPORTED_BACKUP_VERSION',
        message: 'Unsupported backup blob version: $version.',
      ),
    );
  }

  final salt = bytes.sublist(offset, offset + CryptoConstants.argon2SaltBytes);
  offset += CryptoConstants.argon2SaltBytes;

  final nonce = bytes.sublist(
    offset,
    offset + CryptoConstants.xChaCha20NonceBytes,
  );
  offset += CryptoConstants.xChaCha20NonceBytes;

  final ciphertextLen = ByteData.sublistView(bytes).getUint32(offset);
  offset += 4;

  if (ciphertextLen < CryptoConstants.poly1305MacBytes) {
    return const Err<EncryptedBackupBlob, ProtocolFailure>(
      ProtocolFailure(
        code: 'INVALID_BACKUP_CIPHERTEXT_LENGTH',
        message: 'Backup ciphertext length is smaller than the AEAD tag.',
      ),
    );
  }
  if (offset + ciphertextLen != bytes.length) {
    return Err<EncryptedBackupBlob, ProtocolFailure>(
      ProtocolFailure(
        code: 'BACKUP_LENGTH_MISMATCH',
        message:
            'Backup blob length (${bytes.length}) does not match header + '
            'ciphertextLen (${offset + ciphertextLen}).',
      ),
    );
  }

  final ciphertext = bytes.sublist(offset, offset + ciphertextLen);
  return Ok<EncryptedBackupBlob, ProtocolFailure>(
    EncryptedBackupBlob(
      version: version,
      salt: salt,
      nonce: nonce,
      ciphertext: ciphertext,
    ),
  );
}
