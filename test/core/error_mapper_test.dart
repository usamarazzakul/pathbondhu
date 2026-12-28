import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathbondhu/core/errors/error_mapper.dart';
import 'package:pathbondhu/core/errors/failure.dart';

void main() {
  group('ErrorMapper', () {
    test('maps connection timeout to retryable TIMEOUT failure', () {
      final err = DioException(
        requestOptions: RequestOptions(path: '/me/courses'),
        type: DioExceptionType.connectionTimeout,
      );
      final failure = ErrorMapper.fromDio(err);
      expect(failure.code, 'TIMEOUT');
      expect(failure.isRetryable, isTrue);
      expect(failure.message, contains('connection'));
    });

    test('maps connection error to OFFLINE failure', () {
      final err = DioException(
        requestOptions: RequestOptions(path: '/courses'),
        type: DioExceptionType.connectionError,
      );
      final failure = ErrorMapper.fromDio(err);
      expect(failure.code, 'OFFLINE');
      expect(failure.isRetryable, isTrue);
    });

    test('maps TOKEN_EXPIRED to refreshToken action', () {
      final failure = ErrorMapper.fromResponse(
        statusCode: 401,
        body: const <String, Object?>{
          'success': false,
          'error': <String, Object?>{
            'code': 'TOKEN_EXPIRED',
            'message': 'Access token expired',
            'requestId': 'req-123',
          },
        },
      );
      expect(failure.action, FailureAction.refreshToken);
      expect(failure.requestId, 'req-123');
      expect(failure.requiresLogin, isFalse);
    });

    test('maps SESSION_REVOKED to relogin action', () {
      final failure = ErrorMapper.fromResponse(
        statusCode: 401,
        body: const <String, Object?>{
          'error': <String, Object?>{'code': 'SESSION_REVOKED'},
        },
      );
      expect(failure.action, FailureAction.relogin);
      expect(failure.requiresLogin, isTrue);
    });

    test('maps INVALID_CURSOR to resetCursorAndSync', () {
      final failure = ErrorMapper.fromResponse(
        statusCode: 400,
        body: const <String, Object?>{
          'error': <String, Object?>{'code': 'INVALID_CURSOR'},
        },
      );
      expect(failure.action, FailureAction.resetCursorAndSync);
    });

    test('extracts field errors on VALIDATION_ERROR', () {
      final failure = ErrorMapper.fromResponse(
        statusCode: 422,
        body: const <String, Object?>{
          'error': <String, Object?>{
            'code': 'VALIDATION_ERROR',
            'message': 'Check input',
            'details': <Object?>[
              <String, Object?>{'field': 'email', 'message': 'Invalid email'},
            ],
          },
        },
      );
      expect(failure.action, FailureAction.showFieldErrors);
      expect(failure.fieldErrors['email'], 'Invalid email');
    });

    test('parses Retry-After header on RATE_LIMITED', () {
      final failure = ErrorMapper.fromResponse(
        statusCode: 429,
        retryAfterHeader: '12',
        body: const <String, Object?>{
          'error': <String, Object?>{'code': 'RATE_LIMITED'},
        },
      );
      expect(failure.action, FailureAction.waitRetryAfter);
      expect(failure.retryAfterSeconds, 12);
      expect(failure.isRetryable, isTrue);
    });

    test('never leaks raw exception strings for unknown errors', () {
      final failure = ErrorMapper.fromException(StateError('secret internal'));
      expect(failure.code, 'UNKNOWN_ERROR');
      expect(failure.message, isNot(contains('secret internal')));
    });
  });
}
