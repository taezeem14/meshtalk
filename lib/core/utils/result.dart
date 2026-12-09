import 'package:meta/meta.dart';

/// Base sealed hierarchy for all recoverable failures in MeshTalk.
///
/// Each failure carries a user-safe [message] suitable for display in UI or
/// logs, a stable diagnostic [code], and optional internal [cause] /
/// [stackTrace] metadata that is intentionally excluded from [toString] so
/// unredacted exception details never leak into logs.
@immutable
sealed class Failure {
  const Failure({
    required this.message,
    required this.code,
    this.cause,
    this.stackTrace,
  });

  final String message;
  final String code;
  final Object? cause;
  final StackTrace? stackTrace;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other.runtimeType == runtimeType &&
        other is Failure &&
        other.message == message &&
        other.code == code &&
        other.cause == cause;
  }

  @override
  int get hashCode => Object.hash(runtimeType, message, code, cause);

  String get _typeName => switch (this) {
    ProtocolFailure() => 'ProtocolFailure',
    CryptoFailure() => 'CryptoFailure',
    TransportFailure() => 'TransportFailure',
    StorageFailure() => 'StorageFailure',
    PermissionFailure() => 'PermissionFailure',
    ValidationFailure() => 'ValidationFailure',
    RateLimitFailure() => 'RateLimitFailure',
    UnexpectedFailure() => 'UnexpectedFailure',
  };

  @override
  String toString() => '$_typeName(code: $code, message: $message)';
}

/// Wire protocol parsing, framing, version, or envelope validation failure.
final class ProtocolFailure extends Failure {
  const ProtocolFailure({
    required super.message,
    super.code = 'PROTOCOL_ERROR',
    super.cause,
    super.stackTrace,
  });
}

/// Cryptographic operation failure (key generation, AEAD, signature, KDF).
final class CryptoFailure extends Failure {
  const CryptoFailure({
    required super.message,
    super.code = 'CRYPTO_ERROR',
    super.cause,
    super.stackTrace,
  });
}

/// Nearby / link-layer transport failure.
final class TransportFailure extends Failure {
  const TransportFailure({
    required super.message,
    super.code = 'TRANSPORT_ERROR',
    super.cause,
    super.stackTrace,
  });
}

/// Persistent database or secure storage failure.
final class StorageFailure extends Failure {
  const StorageFailure({
    required super.message,
    super.code = 'STORAGE_ERROR',
    super.cause,
    super.stackTrace,
  });
}

/// Missing or revoked runtime OS permission failure.
final class PermissionFailure extends Failure {
  const PermissionFailure({
    required super.message,
    super.code = 'PERMISSION_DENIED',
    super.cause,
    super.stackTrace,
  });
}

/// User input or domain invariant validation failure.
final class ValidationFailure extends Failure {
  const ValidationFailure({
    required super.message,
    super.code = 'VALIDATION_ERROR',
    super.cause,
    super.stackTrace,
  });
}

/// Per-peer or global rate-limit rejection.
final class RateLimitFailure extends Failure {
  const RateLimitFailure({
    required super.message,
    super.code = 'RATE_LIMITED',
    super.cause,
    super.stackTrace,
  });
}

/// Fallback for unanticipated failures caught at boundaries.
final class UnexpectedFailure extends Failure {
  const UnexpectedFailure({
    required super.message,
    super.code = 'UNEXPECTED_ERROR',
    super.cause,
    super.stackTrace,
  });
}

/// Discriminated union representing either a success value [Ok] or a typed
/// [Failure] in [Err].
@immutable
sealed class Result<T, F extends Failure> {
  const Result();

  /// Returns `true` when this result is an [Ok].
  bool get isOk => this is Ok<T, F>;

  /// Returns `true` when this result is an [Err].
  bool get isErr => this is Err<T, F>;

  /// Returns the wrapped value if [Ok], otherwise `null`.
  T? get valueOrNull => switch (this) {
    Ok<T, F>(:final value) => value,
    Err<T, F>() => null,
  };

  /// Returns the wrapped failure if [Err], otherwise `null`.
  F? get failureOrNull => switch (this) {
    Ok<T, F>() => null,
    Err<T, F>(:final failure) => failure,
  };

  /// Transforms the success value while preserving any [Err].
  Result<R, F> map<R>(R Function(T value) transform) => switch (this) {
    Ok<T, F>(:final value) => Ok<R, F>(transform(value)),
    Err<T, F>(:final failure) => Err<R, F>(failure),
  };

  /// Transforms the failure value while preserving any [Ok].
  Result<T, E> mapErr<E extends Failure>(E Function(F failure) transform) =>
      switch (this) {
        Ok<T, F>(:final value) => Ok<T, E>(value),
        Err<T, F>(:final failure) => Err<T, E>(transform(failure)),
      };

  /// Chains another [Result]-producing computation on success.
  Result<R, F> flatMap<R>(Result<R, F> Function(T value) transform) =>
      switch (this) {
        Ok<T, F>(:final value) => transform(value),
        Err<T, F>(:final failure) => Err<R, F>(failure),
      };

  /// Exhaustively handles both branches and returns a single value.
  R fold<R>({
    required R Function(T value) onOk,
    required R Function(F failure) onErr,
  }) => switch (this) {
    Ok<T, F>(:final value) => onOk(value),
    Err<T, F>(:final failure) => onErr(failure),
  };

  /// Returns the success value or computes a fallback from the failure.
  T getOrElse(T Function(F failure) fallback) => switch (this) {
    Ok<T, F>(:final value) => value,
    Err<T, F>(:final failure) => fallback(failure),
  };
}

/// Successful branch of [Result].
final class Ok<T, F extends Failure> extends Result<T, F> {
  const Ok(this.value);

  final T value;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is Ok<T, F> && other.value == value;
  }

  @override
  int get hashCode => Object.hash(Ok, value);

  @override
  String toString() => 'Ok($value)';
}

/// Failure branch of [Result].
final class Err<T, F extends Failure> extends Result<T, F> {
  const Err(this.failure);

  final F failure;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is Err<T, F> && other.failure == failure;
  }

  @override
  int get hashCode => Object.hash(Err, failure);

  @override
  String toString() => 'Err($failure)';
}
