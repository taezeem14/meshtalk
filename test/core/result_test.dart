import 'package:flutter_test/flutter_test.dart';
import 'package:meshtalk/core/utils/result.dart';

void main() {
  group('Failure hierarchy', () {
    test('each Failure subclass exposes default code and safe toString', () {
      final failures = <Failure>[
        const ProtocolFailure(message: 'bad frame', cause: 'secret-detail'),
        const CryptoFailure(message: 'aead failed'),
        const TransportFailure(message: 'peer disconnected'),
        const StorageFailure(message: 'db locked'),
        const PermissionFailure(message: 'bluetooth denied'),
        const ValidationFailure(message: 'name empty'),
        const RateLimitFailure(message: 'too many envelopes'),
        const UnexpectedFailure(message: 'unknown error'),
      ];

      expect(
        failures.map((f) => f.code).toList(),
        <String>[
          'PROTOCOL_ERROR',
          'CRYPTO_ERROR',
          'TRANSPORT_ERROR',
          'STORAGE_ERROR',
          'PERMISSION_DENIED',
          'VALIDATION_ERROR',
          'RATE_LIMITED',
          'UNEXPECTED_ERROR',
        ],
      );

      // Cause must not leak through toString(), and every subclass formats cleanly.
      expect(failures.first.toString(), isNot(contains('secret-detail')));
      expect(
        failures.map((f) => f.toString()).toList(),
        <String>[
          'ProtocolFailure(code: PROTOCOL_ERROR, message: bad frame)',
          'CryptoFailure(code: CRYPTO_ERROR, message: aead failed)',
          'TransportFailure(code: TRANSPORT_ERROR, message: peer disconnected)',
          'StorageFailure(code: STORAGE_ERROR, message: db locked)',
          'PermissionFailure(code: PERMISSION_DENIED, message: bluetooth denied)',
          'ValidationFailure(code: VALIDATION_ERROR, message: name empty)',
          'RateLimitFailure(code: RATE_LIMITED, message: too many envelopes)',
          'UnexpectedFailure(code: UNEXPECTED_ERROR, message: unknown error)',
        ],
      );
    });

    test('supports custom code, equality, and hashCode', () {
      const a = ProtocolFailure(
        message: 'bad version',
        code: 'PROTO_BAD_VER',
        cause: 99,
      );
      const b = ProtocolFailure(
        message: 'bad version',
        code: 'PROTO_BAD_VER',
        cause: 99,
      );
      const c = CryptoFailure(
        message: 'bad version',
        code: 'PROTO_BAD_VER',
        cause: 99,
      );

      expect(a, equals(a));
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
    });
  });

  group('Result', () {
    test('Ok branch behavior, equality, and combinators', () {
      const Result<int, Failure> ok = Ok<int, Failure>(21);

      expect(ok.isOk, isTrue);
      expect(ok.isErr, isFalse);
      expect(ok.valueOrNull, 21);
      expect(ok.failureOrNull, isNull);
      expect(ok.map((v) => v * 2), const Ok<int, Failure>(42));
      expect(
        ok.mapErr((f) => UnexpectedFailure(message: f.message)),
        const Ok<int, UnexpectedFailure>(21),
      );
      expect(
        ok.flatMap((v) => Ok<String, Failure>('val:$v')),
        const Ok<String, Failure>('val:21'),
      );
      expect(
        ok.fold(onOk: (v) => 'ok:$v', onErr: (f) => 'err:${f.code}'),
        'ok:21',
      );
      expect(ok.getOrElse((_) => -1), 21);
      expect(ok, equals(const Ok<int, Failure>(21)));
      expect(ok.hashCode, equals(const Ok<int, Failure>(21).hashCode));
      expect(ok.toString(), 'Ok(21)');
    });

    test('Err branch behavior, equality, and combinators', () {
      const failure = ValidationFailure(message: 'invalid');
      const Result<int, Failure> err = Err<int, Failure>(failure);

      expect(err.isOk, isFalse);
      expect(err.isErr, isTrue);
      expect(err.valueOrNull, isNull);
      expect(err.failureOrNull, failure);
      expect(err.map((v) => v * 2), const Err<int, Failure>(failure));
      expect(
        err.mapErr((f) => ProtocolFailure(message: f.message)),
        const Err<int, ProtocolFailure>(ProtocolFailure(message: 'invalid')),
      );
      expect(
        err.flatMap((v) => Ok<String, Failure>('val:$v')),
        const Err<String, Failure>(failure),
      );
      expect(
        err.fold(onOk: (v) => 'ok:$v', onErr: (f) => 'err:${f.code}'),
        'err:VALIDATION_ERROR',
      );
      expect(err.getOrElse((f) => f.message.length), 7);
      expect(err, equals(const Err<int, Failure>(failure)));
      expect(err.hashCode, equals(const Err<int, Failure>(failure).hashCode));
      expect(
        err.toString(),
        'Err(ValidationFailure(code: VALIDATION_ERROR, message: invalid))',
      );
    });
  });
}
