import 'package:dio/dio.dart';

import 'error_codes.dart';
import 'failure.dart';

/// Maps `DioException` and LMS API error envelopes to typed [Failure] values.
abstract final class ErrorMapper {
  static Failure fromException(Object error) {
    if (error is Failure) return error;
    if (error is DioException) return fromDio(error);
    return const Failure(
      code: 'UNKNOWN_ERROR',
      message: 'Something went wrong. Your saved progress is safe — please retry.',
      action: FailureAction.retry,
    );
  }

  static Failure fromDio(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const Failure(
          code: 'TIMEOUT',
          message: 'The connection took too long. Showing saved data until you retry.',
          action: FailureAction.retry,
        );
      case DioExceptionType.connectionError:
        return const Failure(
          code: 'OFFLINE',
          message: 'You appear to be offline. Saved lessons stay available.',
          action: FailureAction.retry,
        );
      case DioExceptionType.cancel:
        return const Failure(
          code: 'CANCELLED',
          message: 'Request cancelled.',
          action: FailureAction.retry,
        );
      case DioExceptionType.badCertificate:
        return const Failure(
          code: 'NETWORK_SECURITY',
          message: 'Could not verify a secure connection to the server.',
          action: FailureAction.retry,
        );
      case DioExceptionType.badResponse:
      case DioExceptionType.unknown:
        final response = error.response;
        if (response == null) {
          return const Failure(
            code: 'OFFLINE',
            message: 'Could not reach the server. Your saved progress is safe.',
            action: FailureAction.retry,
          );
        }
        return fromResponse(
          statusCode: response.statusCode,
          body: response.data,
          retryAfterHeader: response.headers.value('retry-after'),
        );
    }
  }

  static Failure fromResponse({
    required int? statusCode,
    required Object? body,
    String? retryAfterHeader,
  }) {
    String? code;
    String? serverMessage;
    String? requestId;
    var fieldErrors = const <String, String>{};

    if (body is Map<Object?, Object?>) {
      final errObj = body['error'];
      if (errObj is Map<Object?, Object?>) {
        code = errObj['code']?.toString();
        serverMessage = errObj['message']?.toString();
        requestId = errObj['requestId']?.toString();
        fieldErrors = _parseFieldErrors(errObj['details']);
      }
    }

    final resolvedCode = (code == null || code.isEmpty)
        ? 'HTTP_${statusCode ?? 0}'
        : code;
    final action = ErrorCodes.actionFor(resolvedCode, statusCode);
    final message = (serverMessage != null && serverMessage.trim().isNotEmpty)
        ? serverMessage.trim()
        : ErrorCodes.fallbackMessage(action);

    return Failure(
      code: resolvedCode,
      message: message,
      action: action,
      statusCode: statusCode,
      requestId: requestId,
      retryAfterSeconds: int.tryParse(retryAfterHeader ?? ''),
      fieldErrors: fieldErrors,
    );
  }

  static Map<String, String> _parseFieldErrors(Object? details) {
    if (details is! List<Object?>) return const <String, String>{};
    final result = <String, String>{};
    for (final item in details) {
      if (item is Map<Object?, Object?>) {
        final field = item['field']?.toString();
        final msg = item['message']?.toString();
        if (field != null && field.isNotEmpty && msg != null && msg.isNotEmpty) {
          result[field] = msg;
        }
      }
    }
    return result;
  }
}
