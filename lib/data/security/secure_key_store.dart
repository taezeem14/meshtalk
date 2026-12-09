import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:meshtalk/core/crypto/crypto_service.dart';
import 'package:meshtalk/core/utils/result.dart';

/// Canonical storage key constants for MeshTalk v1 secrets.
abstract final class SecureKeyStoreKeys {
  static const String namespacePrefix = 'meshtalk.v1.';
  static const String secretPrefix = '${namespacePrefix}secret.';

  static const String ed25519Public = '${namespacePrefix}ed25519.pub';
  static const String ed25519Private = '${namespacePrefix}ed25519.sec';
  static const String x25519Public = '${namespacePrefix}x25519.pub';
  static const String x25519Private = '${namespacePrefix}x25519.sec';

  static const List<String> identityKeys = <String>[
    ed25519Public,
    ed25519Private,
    x25519Public,
    x25519Private,
  ];
}

/// Platform-agnostic secure key storage contract for MeshTalk's local
/// cryptographic identity and ancillary secrets (such as the SQLCipher key).
abstract interface class SecureKeyStore {
  /// Loads the persisted local [IdentityKeyBundle], or returns `Ok(null)` if
  /// no identity has been created yet.
  Future<Result<IdentityKeyBundle?, StorageFailure>> loadIdentity();

  /// Persists [bundle] into secure storage after validating key lengths.
  Future<Result<void, StorageFailure>> saveIdentity(IdentityKeyBundle bundle);

  /// Loads the existing identity if present, or generates a fresh identity via
  /// [crypto], persists it, and returns it.
  ///
  /// Never silently overwrites a corrupt or incomplete store.
  Future<Result<IdentityKeyBundle, Failure>> loadOrCreateIdentity(
    CryptoService crypto,
  );

  /// Permanently wipes all MeshTalk identity keys and secrets from storage.
  Future<Result<void, StorageFailure>> deleteAllKeys();

  /// Reads an arbitrary namespaced secret by [key], returning `Ok(null)` if
  /// absent.
  Future<Result<String?, StorageFailure>> readSecret(String key);

  /// Writes an arbitrary namespaced secret [value] under [key].
  Future<Result<void, StorageFailure>> writeSecret(String key, String value);
}

/// Production [SecureKeyStore] backed by [FlutterSecureStorage] configured with
/// Android EncryptedSharedPreferences (Keystore-backed AES-256).
final class FlutterSecureKeyStore implements SecureKeyStore {
  FlutterSecureKeyStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
          );

  final FlutterSecureStorage _storage;

  @override
  Future<Result<IdentityKeyBundle?, StorageFailure>> loadIdentity() async {
    try {
      final edPubRaw = await _storage.read(
        key: SecureKeyStoreKeys.ed25519Public,
      );
      final edSecRaw = await _storage.read(
        key: SecureKeyStoreKeys.ed25519Private,
      );
      final xPubRaw = await _storage.read(key: SecureKeyStoreKeys.x25519Public);
      final xSecRaw = await _storage.read(
        key: SecureKeyStoreKeys.x25519Private,
      );

      return _decodeIdentityRecord(
        edPubRaw: edPubRaw,
        edSecRaw: edSecRaw,
        xPubRaw: xPubRaw,
        xSecRaw: xSecRaw,
      );
    } on Object catch (error, stackTrace) {
      return Err<IdentityKeyBundle?, StorageFailure>(
        StorageFailure(
          code: 'SECURE_STORAGE_READ_FAILED',
          message: 'Failed to read identity keys from secure storage.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<Result<void, StorageFailure>> saveIdentity(
    IdentityKeyBundle bundle,
  ) async {
    final validation = _validateBundleForSave(bundle);
    if (validation != null) {
      return Err<void, StorageFailure>(validation);
    }

    try {
      await _storage.write(
        key: SecureKeyStoreKeys.ed25519Public,
        value: base64Encode(bundle.signing.publicKey),
      );
      await _storage.write(
        key: SecureKeyStoreKeys.ed25519Private,
        value: base64Encode(bundle.signing.privateKey),
      );
      await _storage.write(
        key: SecureKeyStoreKeys.x25519Public,
        value: base64Encode(bundle.encryption.publicKey),
      );
      await _storage.write(
        key: SecureKeyStoreKeys.x25519Private,
        value: base64Encode(bundle.encryption.privateKey),
      );
      return const Ok<void, StorageFailure>(null);
    } on Object catch (error, stackTrace) {
      return Err<void, StorageFailure>(
        StorageFailure(
          code: 'SECURE_STORAGE_WRITE_FAILED',
          message: 'Failed to save identity keys to secure storage.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<Result<IdentityKeyBundle, Failure>> loadOrCreateIdentity(
    CryptoService crypto,
  ) => _loadOrCreateIdentityImpl(this, crypto);

  @override
  Future<Result<void, StorageFailure>> deleteAllKeys() async {
    try {
      final deleted = <String>{};
      for (final key in SecureKeyStoreKeys.identityKeys) {
        await _storage.delete(key: key);
        deleted.add(key);
      }

      final allEntries = await _storage.readAll();
      for (final key in allEntries.keys) {
        if (key.startsWith(SecureKeyStoreKeys.namespacePrefix) &&
            !deleted.contains(key)) {
          await _storage.delete(key: key);
          deleted.add(key);
        }
      }

      return const Ok<void, StorageFailure>(null);
    } on Object catch (error, stackTrace) {
      return Err<void, StorageFailure>(
        StorageFailure(
          code: 'SECURE_STORAGE_DELETE_FAILED',
          message: 'Failed to delete MeshTalk secrets from secure storage.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<Result<String?, StorageFailure>> readSecret(String key) async {
    final storageKey = _normalizeSecretKey(key);
    if (storageKey == null) {
      return const Err<String?, StorageFailure>(
        StorageFailure(
          code: 'INVALID_SECRET_KEY',
          message: 'Secret key must not be empty.',
        ),
      );
    }
    try {
      final value = await _storage.read(key: storageKey);
      return Ok<String?, StorageFailure>(value);
    } on Object catch (error, stackTrace) {
      return Err<String?, StorageFailure>(
        StorageFailure(
          code: 'SECURE_STORAGE_READ_FAILED',
          message: 'Failed to read secret from secure storage.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<Result<void, StorageFailure>> writeSecret(
    String key,
    String value,
  ) async {
    final storageKey = _normalizeSecretKey(key);
    if (storageKey == null) {
      return const Err<void, StorageFailure>(
        StorageFailure(
          code: 'INVALID_SECRET_KEY',
          message: 'Secret key must not be empty.',
        ),
      );
    }
    try {
      await _storage.write(key: storageKey, value: value);
      return const Ok<void, StorageFailure>(null);
    } on Object catch (error, stackTrace) {
      return Err<void, StorageFailure>(
        StorageFailure(
          code: 'SECURE_STORAGE_WRITE_FAILED',
          message: 'Failed to write secret to secure storage.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }
}

/// Deterministic in-memory [SecureKeyStore] for unit, widget, and integration
/// tests.
final class InMemorySecureKeyStore implements SecureKeyStore {
  final Map<String, String> _entries = <String, String>{};

  /// Exposes a read-only view of raw stored entries for test assertions.
  Map<String, String> get rawEntries =>
      Map<String, String>.unmodifiable(_entries);

  /// Injects a raw value directly into the backing map for corruption testing.
  void setRawEntryForTesting(String key, String value) {
    _entries[key] = value;
  }

  @override
  Future<Result<IdentityKeyBundle?, StorageFailure>> loadIdentity() async {
    return _decodeIdentityRecord(
      edPubRaw: _entries[SecureKeyStoreKeys.ed25519Public],
      edSecRaw: _entries[SecureKeyStoreKeys.ed25519Private],
      xPubRaw: _entries[SecureKeyStoreKeys.x25519Public],
      xSecRaw: _entries[SecureKeyStoreKeys.x25519Private],
    );
  }

  @override
  Future<Result<void, StorageFailure>> saveIdentity(
    IdentityKeyBundle bundle,
  ) async {
    final validation = _validateBundleForSave(bundle);
    if (validation != null) {
      return Err<void, StorageFailure>(validation);
    }

    _entries[SecureKeyStoreKeys.ed25519Public] = base64Encode(
      bundle.signing.publicKey,
    );
    _entries[SecureKeyStoreKeys.ed25519Private] = base64Encode(
      bundle.signing.privateKey,
    );
    _entries[SecureKeyStoreKeys.x25519Public] = base64Encode(
      bundle.encryption.publicKey,
    );
    _entries[SecureKeyStoreKeys.x25519Private] = base64Encode(
      bundle.encryption.privateKey,
    );
    return const Ok<void, StorageFailure>(null);
  }

  @override
  Future<Result<IdentityKeyBundle, Failure>> loadOrCreateIdentity(
    CryptoService crypto,
  ) => _loadOrCreateIdentityImpl(this, crypto);

  @override
  Future<Result<void, StorageFailure>> deleteAllKeys() async {
    _entries.removeWhere(
      (key, _) => key.startsWith(SecureKeyStoreKeys.namespacePrefix),
    );
    return const Ok<void, StorageFailure>(null);
  }

  @override
  Future<Result<String?, StorageFailure>> readSecret(String key) async {
    final storageKey = _normalizeSecretKey(key);
    if (storageKey == null) {
      return const Err<String?, StorageFailure>(
        StorageFailure(
          code: 'INVALID_SECRET_KEY',
          message: 'Secret key must not be empty.',
        ),
      );
    }
    return Ok<String?, StorageFailure>(_entries[storageKey]);
  }

  @override
  Future<Result<void, StorageFailure>> writeSecret(
    String key,
    String value,
  ) async {
    final storageKey = _normalizeSecretKey(key);
    if (storageKey == null) {
      return const Err<void, StorageFailure>(
        StorageFailure(
          code: 'INVALID_SECRET_KEY',
          message: 'Secret key must not be empty.',
        ),
      );
    }
    _entries[storageKey] = value;
    return const Ok<void, StorageFailure>(null);
  }
}

Future<Result<IdentityKeyBundle, Failure>> _loadOrCreateIdentityImpl(
  SecureKeyStore store,
  CryptoService crypto,
) async {
  final loadResult = await store.loadIdentity();
  switch (loadResult) {
    case Err<IdentityKeyBundle?, StorageFailure>(:final failure):
      return Err<IdentityKeyBundle, Failure>(failure);
    case Ok<IdentityKeyBundle?, StorageFailure>(value: final existing?):
      return Ok<IdentityKeyBundle, Failure>(existing);
    case Ok<IdentityKeyBundle?, StorageFailure>(value: null):
      break;
  }

  final generatedResult = await crypto.generateIdentity();
  final IdentityKeyBundle created;
  switch (generatedResult) {
    case Ok<IdentityKeyBundle, CryptoFailure>(:final value):
      created = value;
    case Err<IdentityKeyBundle, CryptoFailure>(:final failure):
      return Err<IdentityKeyBundle, Failure>(failure);
  }

  final saveResult = await store.saveIdentity(created);
  switch (saveResult) {
    case Ok<void, StorageFailure>():
      return Ok<IdentityKeyBundle, Failure>(created);
    case Err<void, StorageFailure>(:final failure):
      return Err<IdentityKeyBundle, Failure>(failure);
  }
}

StorageFailure? _validateBundleForSave(IdentityKeyBundle bundle) {
  if (bundle.signing.publicKey.length !=
      CryptoConstants.ed25519PublicKeyBytes) {
    return const StorageFailure(
      code: 'INVALID_KEY_LENGTH',
      message: 'Ed25519 public key must be 32 bytes.',
    );
  }
  if (bundle.signing.privateKey.length !=
      CryptoConstants.ed25519PrivateKeyBytes) {
    return const StorageFailure(
      code: 'INVALID_KEY_LENGTH',
      message: 'Ed25519 private key must be 64 bytes.',
    );
  }
  if (bundle.encryption.publicKey.length != CryptoConstants.x25519KeyBytes) {
    return const StorageFailure(
      code: 'INVALID_KEY_LENGTH',
      message: 'X25519 public key must be 32 bytes.',
    );
  }
  if (bundle.encryption.privateKey.length != CryptoConstants.x25519KeyBytes) {
    return const StorageFailure(
      code: 'INVALID_KEY_LENGTH',
      message: 'X25519 private key must be 32 bytes.',
    );
  }
  return null;
}

Result<IdentityKeyBundle?, StorageFailure> _decodeIdentityRecord({
  required String? edPubRaw,
  required String? edSecRaw,
  required String? xPubRaw,
  required String? xSecRaw,
}) {
  final allNull =
      edPubRaw == null &&
      edSecRaw == null &&
      xPubRaw == null &&
      xSecRaw == null;
  if (allNull) {
    return const Ok<IdentityKeyBundle?, StorageFailure>(null);
  }

  if (edPubRaw == null ||
      edSecRaw == null ||
      xPubRaw == null ||
      xSecRaw == null) {
    return const Err<IdentityKeyBundle?, StorageFailure>(
      StorageFailure(
        code: 'INCOMPLETE_IDENTITY_STORE',
        message: 'Secure storage contains an incomplete identity key bundle.',
      ),
    );
  }

  final Uint8List edPub;
  final Uint8List edSec;
  final Uint8List xPub;
  final Uint8List xSec;
  try {
    edPub = base64Decode(edPubRaw);
    edSec = base64Decode(edSecRaw);
    xPub = base64Decode(xPubRaw);
    xSec = base64Decode(xSecRaw);
  } on FormatException catch (error, stackTrace) {
    return Err<IdentityKeyBundle?, StorageFailure>(
      StorageFailure(
        code: 'CORRUPT_KEY_ENCODING',
        message: 'Stored identity key is not valid Base64.',
        cause: error,
        stackTrace: stackTrace,
      ),
    );
  }

  if (edPub.length != CryptoConstants.ed25519PublicKeyBytes ||
      edSec.length != CryptoConstants.ed25519PrivateKeyBytes ||
      xPub.length != CryptoConstants.x25519KeyBytes ||
      xSec.length != CryptoConstants.x25519KeyBytes) {
    return const Err<IdentityKeyBundle?, StorageFailure>(
      StorageFailure(
        code: 'CORRUPT_KEY_LENGTH',
        message: 'Stored identity key length does not match expected key size.',
      ),
    );
  }

  return Ok<IdentityKeyBundle?, StorageFailure>(
    IdentityKeyBundle(
      signing: KeyPairBytes(publicKey: edPub, privateKey: edSec),
      encryption: KeyPairBytes(publicKey: xPub, privateKey: xSec),
    ),
  );
}

String? _normalizeSecretKey(String key) {
  final trimmed = key.trim();
  if (trimmed.isEmpty) {
    return null;
  }
  if (trimmed.startsWith(SecureKeyStoreKeys.namespacePrefix)) {
    return trimmed;
  }
  return '${SecureKeyStoreKeys.secretPrefix}$trimmed';
}
