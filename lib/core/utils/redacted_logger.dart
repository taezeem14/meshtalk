import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

import 'package:meshtalk/core/utils/clock.dart';
import 'package:meta/meta.dart';

/// Severity levels for redacted diagnostic logs.
enum LogLevel {
  debug,
  info,
  warning,
  error,
}

/// Immutable log entry stored in [RedactedLogger]'s rolling buffer.
@immutable
final class LogEntry {
  const LogEntry({
    required this.timestampUtc,
    required this.level,
    required this.tag,
    required this.message,
  });

  final DateTime timestampUtc;
  final LogLevel level;
  final String tag;
  final String message;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is LogEntry &&
        other.timestampUtc == timestampUtc &&
        other.level == level &&
        other.tag == tag &&
        other.message == message;
  }

  @override
  int get hashCode => Object.hash(timestampUtc, level, tag, message);

  @override
  String toString() =>
      '[${timestampUtc.toUtc().toIso8601String()}] [${level.name.toUpperCase()}] [$tag] $message';
}

/// Returns a safe 4-byte lowercase hex prefix followed by `...` for
/// diagnostics (such as non-sensitive envelope `msgId` prefixes).
///
/// Never exposes more than 4 bytes (8 hex characters).
String redactTag(Uint8List bytes) {
  if (bytes.isEmpty) {
    return 'empty';
  }
  final prefixLength = bytes.length < 4 ? bytes.length : 4;
  final buffer = StringBuffer();
  for (var i = 0; i < prefixLength; i++) {
    buffer.write(bytes[i].toRadixString(16).padLeft(2, '0'));
  }
  buffer.write('...');
  return buffer.toString();
}

/// Local, bounded, privacy-first diagnostic logger that automatically strips
/// and masks sensitive material before buffering.
///
/// Redacts:
/// - Explicitly registered sensitive byte sequences and strings
/// - Key/value pairs whose key matches sensitive field names (`key`, `secret`,
///   `priv`, `seed`, `passphrase`, `password`, `plaintext`, `body`, `token`)
/// - Long hexadecimal strings (>= 32 hex chars)
/// - Long Base64 / Base64URL strings (>= 32 chars)
final class RedactedLogger {
  RedactedLogger({
    MeshClock? clock,
    this.maxEntries = defaultMaxEntries,
    this.minLevel = LogLevel.debug,
  }) : _clock = clock ?? const SystemMeshClock() {
    if (maxEntries <= 0) {
      throw ArgumentError.value(
        maxEntries,
        'maxEntries',
        'maxEntries must be greater than zero.',
      );
    }
  }

  static const int defaultMaxEntries = 500;
  static const String redactedMarker = '[REDACTED]';

  final MeshClock _clock;
  final int maxEntries;
  final LogLevel minLevel;

  final Queue<LogEntry> _buffer = Queue<LogEntry>();
  final Set<String> _registeredSecrets = <String>{};

  // Matches sensitive key=value, key: value, or JSON "key": "value" patterns,
  // skipping values that are already redacted (e.g. `[REDACTED]` or `[REDACTED 32B]`).
  static final RegExp _sensitiveKeyValuePattern = RegExp(
    '(["'
    "'"
    r']?\b[\w-]*(?:key|secret|priv|seed|passphrase|password|plaintext|body|token)[\w-]*["'
    "'"
    r']?\s*[:=]\s*)(?!\[REDACTED(?:\s+\d+B)?\])(?:"[^"]*"|'
    r"'[^']*'|[^\s,;&}\]]+)",
    caseSensitive: false,
  );

  // Matches long hex strings (>= 32 hex chars, with optional 0x prefix).
  static final RegExp _longHexPattern = RegExp(
    '(?<![0-9a-fA-F])(?:0[xX])?[0-9a-fA-F]{32,}(?![0-9a-fA-F])',
  );

  // Matches standard Base64 strings of length >= 32 (including padding).
  static final RegExp _longStandardBase64Pattern = RegExp(
    '(?<![A-Za-z0-9+/=])[A-Za-z0-9+/]{32,}={0,2}(?![A-Za-z0-9+/=])',
  );

  // Matches Base64URL strings of length >= 32 containing mixed-case or digits
  // with URL-safe symbols (`-`, `_`), avoiding plain lowercase snake_case words.
  static final RegExp _longBase64UrlPattern = RegExp(
    '(?<![A-Za-z0-9+/_=-])(?=[A-Za-z0-9+/_-]*[A-Z])(?=[A-Za-z0-9+/_-]*[0-9_-])[A-Za-z0-9+/_-]{32,}={0,2}(?![A-Za-z0-9+/_=-])',
  );

  /// Registers a sensitive string (e.g. passphrase or message plaintext) so
  /// any future appearance is unconditionally replaced with `[REDACTED]`.
  void registerSensitiveString(String secret) {
    if (secret.isEmpty) {
      return;
    }
    _registeredSecrets.add(secret);
  }

  /// Registers raw sensitive bytes (e.g. private keys or symmetric keys) in
  /// hex, standard Base64, Base64URL, and unpadded Base64URL representations
  /// so any accidental formatting of those bytes is unconditionally redacted.
  void registerSensitiveBytes(Uint8List bytes) {
    if (bytes.isEmpty) {
      return;
    }
    final hex = _bytesToHex(bytes);
    final b64 = base64Encode(bytes);
    final b64Url = base64UrlEncode(bytes);
    final b64UrlNoPad = b64Url.replaceAll('=', '');

    _registeredSecrets
      ..add(hex)
      ..add(b64)
      ..add(b64Url);
    if (b64UrlNoPad.isNotEmpty) {
      _registeredSecrets.add(b64UrlNoPad);
    }
  }

  /// Clears all registered sensitive patterns.
  void clearSensitiveRegistry() {
    _registeredSecrets.clear();
  }

  /// Sanitizes [input] by redacting registered secrets, sensitive key-value
  /// fields, long hex strings, and long Base64 strings.
  String sanitize(String input) {
    if (input.isEmpty) {
      return input;
    }

    var output = input;

    // 1. Replace explicitly registered secrets longest-first to avoid partial leaks.
    if (_registeredSecrets.isNotEmpty) {
      final sortedSecrets = _registeredSecrets.toList()
        ..sort((a, b) => b.length.compareTo(a.length));
      for (final secret in sortedSecrets) {
        final pattern = RegExp(RegExp.escape(secret), caseSensitive: false);
        output = output.replaceAll(pattern, redactedMarker);
      }
    }

    // 2. Redact sensitive key=value / key: value / JSON "key": "value" patterns.
    output = output.replaceAllMapped(
      _sensitiveKeyValuePattern,
      (match) => '${match.group(1)}$redactedMarker',
    );

    // 3. Redact long hex strings (>= 32 hex chars).
    output = output.replaceAll(_longHexPattern, redactedMarker);

    // 4. Redact long Base64 and Base64URL strings (>= 32 chars).
    output = output.replaceAll(_longStandardBase64Pattern, redactedMarker);
    output = output.replaceAll(_longBase64UrlPattern, redactedMarker);

    return output;
  }

  /// Appends a redacted entry at [level] if `level.index >= minLevel.index`.
  void log(LogLevel level, String tag, String message) {
    if (level.index < minLevel.index) {
      return;
    }
    final entry = LogEntry(
      timestampUtc: _clock.nowUtc(),
      level: level,
      tag: sanitize(tag),
      message: sanitize(message),
    );
    while (_buffer.length >= maxEntries) {
      _buffer.removeFirst();
    }
    _buffer.addLast(entry);
  }

  void debug(String tag, String message) => log(LogLevel.debug, tag, message);

  void info(String tag, String message) => log(LogLevel.info, tag, message);

  void warning(String tag, String message) =>
      log(LogLevel.warning, tag, message);

  void error(String tag, String message) => log(LogLevel.error, tag, message);

  /// Returns an unmodifiable chronological snapshot of buffered entries.
  List<LogEntry> get entries => List<LogEntry>.unmodifiable(_buffer);

  /// Current number of buffered log entries.
  int get length => _buffer.length;

  /// Removes all buffered entries (does not clear registered secrets).
  void clear() => _buffer.clear();

  /// Exports all buffered entries as a newline-delimited diagnostic string.
  String exportFormatted() => _buffer.map((e) => e.toString()).join('\n');

  static String _bytesToHex(Uint8List bytes) {
    final buffer = StringBuffer();
    for (final byte in bytes) {
      buffer.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}
