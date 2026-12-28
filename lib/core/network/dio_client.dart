import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants.dart';
import '../errors/error_mapper.dart';
import '../errors/failure.dart';
import '../storage/token_store.dart';
import 'backoff.dart';

/// Callback injected once Auth is wired so `TOKEN_EXPIRED` refreshes once.
typedef TokenRefreshCallback = Future<StoredTokens?> Function(String refreshToken);

/// Callback invoked when the server rejects a session (`relogin` errors).
typedef SessionRevokedCallback = Future<void> Function();

/// Configures the shared `Dio` instance with explicit timeouts, Bearer auth,
/// single-flight token refresh on `TOKEN_EXPIRED`, and idempotent retry backoff.
Dio buildApiDio({
  required TokenStore tokenStore,
  TokenRefreshCallback? onRefresh,
  SessionRevokedCallback? onSessionRevoked,
  String baseUrl = AppConstants.apiBaseUrl,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(milliseconds: AppConstants.connectTimeoutMs),
      receiveTimeout: const Duration(milliseconds: AppConstants.receiveTimeoutMs),
      sendTimeout: const Duration(milliseconds: AppConstants.sendTimeoutMs),
      headers: const <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  Future<StoredTokens?>? pendingRefresh;

  dio.interceptors.add(
    QueuedInterceptorsWrapper(
      onRequest: (options, handler) async {
        final tokens = await tokenStore.readTokens();
        if (tokens != null && !options.headers.containsKey('Authorization')) {
          options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        final failure = ErrorMapper.fromDio(error);
        final req = error.requestOptions;

        if (failure.action == FailureAction.refreshToken &&
            onRefresh != null &&
            req.extra['pb_refreshed'] != true) {
          final current = await tokenStore.readTokens();
          if (current != null) {
            pendingRefresh ??= onRefresh(current.refreshToken).whenComplete(
              () => pendingRefresh = null,
            );
            final updated = await pendingRefresh;
            if (updated != null) {
              await tokenStore.saveTokens(updated);
              req.extra['pb_refreshed'] = true;
              req.headers['Authorization'] = 'Bearer ${updated.accessToken}';
              try {
                final retryResponse = await dio.fetch<dynamic>(req);
                handler.resolve(retryResponse);
                return;
              } on DioException catch (retryError) {
                handler.next(retryError);
                return;
              }
            }
          }
          if (onSessionRevoked != null) await onSessionRevoked();
          handler.next(error);
          return;
        }

        if (failure.requiresLogin && onSessionRevoked != null) {
          await onSessionRevoked();
          handler.next(error);
          return;
        }

        final isIdempotent = _isIdempotent(req);
        final attempt = (req.extra['pb_retry'] as int?) ?? 0;
        if (isIdempotent &&
            failure.isRetryable &&
            attempt < AppConstants.maxIdempotentRetries) {
          final wait = failure.retryAfterSeconds != null
              ? Duration(seconds: failure.retryAfterSeconds!)
              : Backoff.compute(attempt);
          await Future<void>.delayed(wait);
          req.extra['pb_retry'] = attempt + 1;
          try {
            final retryResponse = await dio.fetch<dynamic>(req);
            handler.resolve(retryResponse);
            return;
          } on DioException catch (retryError) {
            handler.next(retryError);
            return;
          }
        }

        handler.next(error);
      },
    ),
  );

  return dio;
}

bool _isIdempotent(RequestOptions req) {
  final method = req.method.toUpperCase();
  if (method == 'GET' || method == 'HEAD') return true;
  return req.headers.containsKey('Idempotency-Key') ||
      req.extra['pb_idempotent'] == true;
}

final Provider<Dio> dioProvider = Provider<Dio>(
  (ref) => buildApiDio(tokenStore: ref.watch(tokenStoreProvider)),
);
