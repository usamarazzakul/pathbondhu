import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock_provider.dart';
import '../../core/constants.dart';
import '../../core/network/dio_client.dart';
import '../../core/network/ws_client.dart';
import '../../core/network/ws_frame.dart';
import '../../core/storage/local_database.dart';
import '../../core/storage/sync_queue/outbox_store.dart';
import '../../core/storage/token_store.dart';
import '../../data/datasources/local_cache_store.dart';
import '../../data/models/auth_dto.dart';
import '../../data/models/learning_dto.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/repositories/learning_repository_impl.dart';
import '../../data/repositories/sync_repository_impl.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/learning_repository.dart';
import '../../domain/repositories/sync_repository.dart';

final Provider<LocalCacheStore> localCacheStoreProvider =
    Provider<LocalCacheStore>(
      (ref) => LocalCacheStore(
        ref.watch(localDatabaseProvider),
        ref.watch(clockProvider),
      ),
    );

/// Separate bare Dio for token refresh so refresh never loops through interceptor.
final Provider<Dio> _refreshDioProvider = Provider<Dio>(
  (ref) => Dio(BaseOptions(baseUrl: AppConstants.apiBaseUrl)),
);

final Provider<Dio> apiDioProvider = Provider<Dio>((ref) {
  final tokenStore = ref.watch(tokenStoreProvider);
  final refreshDio = ref.watch(_refreshDioProvider);
  final localDb = ref.watch(localDatabaseProvider);

  return buildApiDio(
    tokenStore: tokenStore,
    onRefresh: (refreshToken) async {
      try {
        final res = await refreshDio.post<dynamic>(
          '/auth/refresh',
          data: <String, dynamic>{'refreshToken': refreshToken},
        );
        final data = LearningDto.asMap(LearningDto.asMap(res.data)['data']);
        return AuthDto.parseTokenPair(data);
      } on DioException {
        return null;
      }
    },
    onSessionRevoked: () async {
      await tokenStore.clear();
      await localDb.clearAllUserData();
    },
  );
});

final Provider<AuthRepository> authRepositoryProvider =
    Provider<AuthRepository>(
      (ref) => AuthRepositoryImpl(
        dio: ref.watch(apiDioProvider),
        tokenStore: ref.watch(tokenStoreProvider),
        cache: ref.watch(localCacheStoreProvider),
        localDb: ref.watch(localDatabaseProvider),
      ),
    );

final Provider<LearningRepository> learningRepositoryProvider =
    Provider<LearningRepository>(
      (ref) => LearningRepositoryImpl(
        dio: ref.watch(apiDioProvider),
        cache: ref.watch(localCacheStoreProvider),
        outbox: ref.watch(outboxStoreProvider),
        clock: ref.watch(clockProvider),
      ),
    );

final Provider<SyncRepository> syncRepositoryProvider =
    Provider<SyncRepository>(
      (ref) => SyncRepositoryImpl(
        dio: ref.watch(apiDioProvider),
        localDb: ref.watch(localDatabaseProvider),
        cache: ref.watch(localCacheStoreProvider),
        outbox: ref.watch(outboxStoreProvider),
        clock: ref.watch(clockProvider),
      ),
    );

final StreamProvider<int> pendingSyncCountProvider = StreamProvider<int>(
  (ref) async* {
    final outbox = ref.watch(outboxStoreProvider);
    yield await outbox.pendingCount();
    yield* outbox.pendingCountStream;
  },
);

final Provider<WsClient> wsClientProvider = Provider<WsClient>((ref) {
  final tokenStore = ref.watch(tokenStoreProvider);
  final client = WsClient(
    readToken: () async => (await tokenStore.readTokens())?.accessToken,
    onRefreshToken: () async => (await tokenStore.readTokens())?.accessToken,
    onSessionRevoked: () => unawaited(tokenStore.clear()),
  );
  ref.onDispose(() => unawaited(client.dispose()));
  return client;
});

final StreamProvider<WsStatus> wsStatusProvider = StreamProvider<WsStatus>(
  (ref) async* {
    final ws = ref.watch(wsClientProvider);
    yield ws.status;
    yield* ws.statuses;
  },
);
