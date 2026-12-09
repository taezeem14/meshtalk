import 'dart:convert';
import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:meshtalk/core/crypto/crypto_service.dart';
import 'package:meshtalk/core/utils/redacted_logger.dart';
import 'package:meshtalk/core/utils/result.dart';
import 'package:meta/meta.dart';

const ListEquality<int> _qrByteEquality = ListEquality<int>();

/// Strict unpadded Base64URL character pattern (43 chars for 32 raw bytes).
final RegExp _unpaddedBase64UrlKeyPattern = RegExp(r'^[A-Za-z0-9_-]{43}$');

/// Immutable contact identity payload encoded in MeshTalk v1 QR codes.
///
/// Canonical URI representation:
/// `meshtalk://v1/contact?ed=<base64UrlNoPad>&x=<base64UrlNoPad>&n=<uriEncodedName>`
///
/// [toString] uses [redactTag] for cryptographic public keys and never dumps
/// full raw key material.
@immutable
final class QrContactPayload {
  QrContactPayload({
    required Uint8List signingPublicKey,
    required Uint8List encryptionPublicKey,
    required this.displayName,
    this.version = currentVersion,
  }) : signingPublicKey = Uint8List.fromList(
         signingPublicKey,
       ).asUnmodifiableView(),
       encryptionPublicKey = Uint8List.fromList(
         encryptionPublicKey,
       ).asUnmodifiableView();

  static const int currentVersion = 1;
  static const String uriScheme = 'meshtalk';
  static const String uriHostV1 = 'v1';
  static const String uriPathContact = '/contact';
  static const int maxUriLength = 512;
  static const int minDisplayNameLength = 1;
  static const int maxDisplayNameLength = 64;

  /// Payload schema version (must be `1` in v1).
  final int version;

  /// 32-byte Ed25519 long-term signing public key.
  final Uint8List signingPublicKey;

  /// 32-byte X25519 long-term encryption public key.
  final Uint8List encryptionPublicKey;

  /// Contact display name (`1..64` trimmed characters, no ASCII control chars).
  final String displayName;

  /// Encodes this payload into its canonical MeshTalk v1 QR contact URI.
  ///
  /// Throws [ArgumentError] if any field violates v1 invariants or the
  /// resulting URI exceeds [maxUriLength] characters.
  String toUri() {
    if (version != currentVersion) {
      throw ArgumentError.value(
        version,
        'version',
        'Only QR contact payload version $currentVersion is supported.',
      );
    }
    if (signingPublicKey.length != CryptoConstants.ed25519PublicKeyBytes) {
      throw ArgumentError.value(
        signingPublicKey.length,
        'signingPublicKey.length',
        'signingPublicKey must be ${CryptoConstants.ed25519PublicKeyBytes} bytes.',
      );
    }
    if (encryptionPublicKey.length != CryptoConstants.x25519KeyBytes) {
      throw ArgumentError.value(
        encryptionPublicKey.length,
        'encryptionPublicKey.length',
        'encryptionPublicKey must be ${CryptoConstants.x25519KeyBytes} bytes.',
      );
    }
    if (_isAllZero(encryptionPublicKey)) {
      throw ArgumentError.value(
        encryptionPublicKey,
        'encryptionPublicKey',
        'encryptionPublicKey must not be all-zero.',
      );
    }
    final nameFailure = _validateDisplayName(displayName);
    if (nameFailure != null) {
      throw ArgumentError.value(
        displayName,
        'displayName',
        nameFailure.message,
      );
    }

    final trimmedName = displayName.trim();
    final edEncoded = _encodeBase64UrlNoPad(signingPublicKey);
    final xEncoded = _encodeBase64UrlNoPad(encryptionPublicKey);
    final nameEncoded = Uri.encodeComponent(trimmedName);

    final uri =
        '$uriScheme://$uriHostV1$uriPathContact'
        '?ed=$edEncoded&x=$xEncoded&n=$nameEncoded';

    if (uri.length > maxUriLength) {
      throw ArgumentError(
        'Encoded QR contact URI (${uri.length} chars) exceeds maximum '
        '$maxUriLength characters.',
      );
    }
    return uri;
  }

  /// Strictly parses and validates an untrusted MeshTalk QR contact URI string.
  ///
  /// Never throws on malformed, truncated, oversized, or hostile input.
  static Result<QrContactPayload, ValidationFailure> parseUri(String raw) {
    if (raw.isEmpty) {
      return const Err<QrContactPayload, ValidationFailure>(
        ValidationFailure(
          code: 'EMPTY_URI',
          message: 'QR contact URI must not be empty.',
        ),
      );
    }
    if (raw.length > maxUriLength) {
      return Err<QrContactPayload, ValidationFailure>(
        ValidationFailure(
          code: 'URI_TOO_LONG',
          message:
              'QR contact URI (${raw.length} chars) exceeds maximum '
              '$maxUriLength characters.',
        ),
      );
    }
    if (_containsAsciiControlChar(raw)) {
      return const Err<QrContactPayload, ValidationFailure>(
        ValidationFailure(
          code: 'CONTROL_CHAR_IN_URI',
          message:
              'QR contact URI contains disallowed ASCII control characters.',
        ),
      );
    }

    final queryIndex = raw.indexOf('?');
    if (queryIndex != -1 &&
        !_hasValidPercentEncoding(raw.substring(queryIndex + 1))) {
      return const Err<QrContactPayload, ValidationFailure>(
        ValidationFailure(
          code: 'MALFORMED_QUERY',
          message: 'QR contact URI contains malformed percent-encoding.',
        ),
      );
    }

    final Uri? uri;
    try {
      uri = Uri.tryParse(raw);
    } on FormatException {
      return const Err<QrContactPayload, ValidationFailure>(
        ValidationFailure(
          code: 'MALFORMED_URI',
          message: 'QR contact URI is syntactically invalid.',
        ),
      );
    }
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
      return const Err<QrContactPayload, ValidationFailure>(
        ValidationFailure(
          code: 'MALFORMED_URI',
          message: 'QR contact URI is syntactically invalid.',
        ),
      );
    }
    if (uri.scheme != uriScheme) {
      return Err<QrContactPayload, ValidationFailure>(
        ValidationFailure(
          code: 'INVALID_SCHEME',
          message: 'Unsupported QR URI scheme: ${uri.scheme}.',
        ),
      );
    }
    if (uri.userInfo.isNotEmpty || uri.hasPort || uri.hasFragment) {
      return const Err<QrContactPayload, ValidationFailure>(
        ValidationFailure(
          code: 'MALFORMED_URI',
          message:
              'QR contact URI must not contain userInfo, port, or fragment.',
        ),
      );
    }
    if (uri.host != uriHostV1) {
      return Err<QrContactPayload, ValidationFailure>(
        ValidationFailure(
          code: 'UNSUPPORTED_VERSION',
          message: 'Unsupported QR contact URI version host: ${uri.host}.',
        ),
      );
    }
    if (uri.path != uriPathContact) {
      return Err<QrContactPayload, ValidationFailure>(
        ValidationFailure(
          code: 'INVALID_PATH',
          message: 'Invalid QR contact URI path: ${uri.path}.',
        ),
      );
    }

    final Map<String, List<String>> allParams;
    try {
      allParams = uri.queryParametersAll;
    } on FormatException {
      return const Err<QrContactPayload, ValidationFailure>(
        ValidationFailure(
          code: 'MALFORMED_QUERY',
          message: 'QR contact URI contains malformed percent-encoding.',
        ),
      );
    }

    final edValues = allParams['ed'];
    final xValues = allParams['x'];
    final nValues = allParams['n'];

    if (edValues == null || edValues.length != 1) {
      return const Err<QrContactPayload, ValidationFailure>(
        ValidationFailure(
          code: 'MISSING_OR_DUPLICATE_ED_KEY',
          message:
              'QR contact URI must contain exactly one "ed" key parameter.',
        ),
      );
    }
    if (xValues == null || xValues.length != 1) {
      return const Err<QrContactPayload, ValidationFailure>(
        ValidationFailure(
          code: 'MISSING_OR_DUPLICATE_X_KEY',
          message: 'QR contact URI must contain exactly one "x" key parameter.',
        ),
      );
    }
    if (nValues == null || nValues.length != 1) {
      return const Err<QrContactPayload, ValidationFailure>(
        ValidationFailure(
          code: 'MISSING_OR_DUPLICATE_NAME',
          message:
              'QR contact URI must contain exactly one "n" name parameter.',
        ),
      );
    }

    final signingKey = _decodeStrict32ByteKey(edValues.single);
    if (signingKey == null) {
      return const Err<QrContactPayload, ValidationFailure>(
        ValidationFailure(
          code: 'INVALID_SIGNING_KEY',
          message: 'Parameter "ed" must be a canonical 32-byte Base64URL key.',
        ),
      );
    }

    final encryptionKey = _decodeStrict32ByteKey(xValues.single);
    if (encryptionKey == null || _isAllZero(encryptionKey)) {
      return const Err<QrContactPayload, ValidationFailure>(
        ValidationFailure(
          code: 'INVALID_ENCRYPTION_KEY',
          message:
              'Parameter "x" must be a valid canonical 32-byte Base64URL key.',
        ),
      );
    }

    final rawName = nValues.single;
    final nameFailure = _validateDisplayName(rawName);
    if (nameFailure != null) {
      return Err<QrContactPayload, ValidationFailure>(nameFailure);
    }

    return Ok<QrContactPayload, ValidationFailure>(
      QrContactPayload(
        signingPublicKey: signingKey,
        encryptionPublicKey: encryptionKey,
        displayName: rawName.trim(),
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is QrContactPayload &&
        other.version == version &&
        _qrByteEquality.equals(other.signingPublicKey, signingPublicKey) &&
        _qrByteEquality.equals(
          other.encryptionPublicKey,
          encryptionPublicKey,
        ) &&
        other.displayName == displayName;
  }

  @override
  int get hashCode => Object.hash(
    version,
    _qrByteEquality.hash(signingPublicKey),
    _qrByteEquality.hash(encryptionPublicKey),
    displayName,
  );

  @override
  String toString() =>
      'QrContactPayload('
      'version: $version, '
      'signingPublicKey: ${redactTag(signingPublicKey)}, '
      'encryptionPublicKey: ${redactTag(encryptionPublicKey)}, '
      'displayName: $displayName)';

  static String _encodeBase64UrlNoPad(Uint8List bytes) =>
      base64UrlEncode(bytes).replaceAll('=', '');

  static Uint8List? _decodeStrict32ByteKey(String encoded) {
    if (!_unpaddedBase64UrlKeyPattern.hasMatch(encoded)) {
      return null;
    }
    try {
      final decoded = base64Url.decode(base64Url.normalize(encoded));
      if (decoded.length != 32) {
        return null;
      }
      // Enforce canonical unpadded encoding (rejects non-zero trailing bits).
      if (_encodeBase64UrlNoPad(decoded) != encoded) {
        return null;
      }
      return decoded;
    } on FormatException {
      return null;
    }
  }

  static ValidationFailure? _validateDisplayName(String rawName) {
    if (_containsAsciiControlChar(rawName)) {
      return const ValidationFailure(
        code: 'CONTROL_CHAR_IN_NAME',
        message: 'Display name must not contain ASCII control characters.',
      );
    }
    final trimmed = rawName.trim();
    if (trimmed.length < minDisplayNameLength) {
      return const ValidationFailure(
        code: 'EMPTY_DISPLAY_NAME',
        message: 'Display name must not be empty.',
      );
    }
    if (trimmed.length > maxDisplayNameLength) {
      return const ValidationFailure(
        code: 'DISPLAY_NAME_TOO_LONG',
        message:
            'Display name must be at most $maxDisplayNameLength characters.',
      );
    }
    return null;
  }

  static bool _containsAsciiControlChar(String value) {
    for (var i = 0; i < value.length; i++) {
      final unit = value.codeUnitAt(i);
      if (unit <= 0x1F || unit == 0x7F) {
        return true;
      }
    }
    return false;
  }

  static bool _hasValidPercentEncoding(String value) {
    for (var i = 0; i < value.length; i++) {
      if (value.codeUnitAt(i) == 0x25) {
        if (i + 2 >= value.length ||
            !_isHexDigit(value.codeUnitAt(i + 1)) ||
            !_isHexDigit(value.codeUnitAt(i + 2))) {
          return false;
        }
        i += 2;
      }
    }
    return true;
  }

  static bool _isHexDigit(int codeUnit) =>
      (codeUnit >= 0x30 && codeUnit <= 0x39) || // 0-9
      (codeUnit >= 0x41 && codeUnit <= 0x46) || // A-F
      (codeUnit >= 0x61 && codeUnit <= 0x66); // a-f

  static bool _isAllZero(Uint8List bytes) {
    var acc = 0;
    for (final byte in bytes) {
      acc |= byte;
    }
    return acc == 0;
  }
}
