import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import '../../core/errors/error_mapper.dart';
import '../../core/errors/failure.dart';
import '../../core/errors/result.dart';
import '../../core/network/backoff.dart';
import '../../core/storage/local_database.dart';
import '../../core/storage/sync_queue/outbox_store.dart';
import '../../domain/entities/progress.dart';
import '../../domain/repositories/sync_repository.dart';
import '../datasources/local_cache_store.dart';
import '../models/learning_dto.dart';
import '../models/sync_enums.dart';

/// Executes outbox `POST /sync/push` followed by cursor `GET /sync/pull` loop.
final class SyncRepositoryImpl implements SyncRepository {
  SyncRepositoryImpl({
    required this._dio,
    required this._localDb,
    required this._cache,
    required this._outbox,
    required this._clock,
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  final Dio _dio;
  final LocalDatabase _localDb;
  final LocalCacheStore _cache;
  final OutboxStore _outbox;
  final Clock _clock;
  final Uuid _uuid;

  String? _lastError;
  bool _running = false;
  static const String _lastSyncedKey = 'last_synced_at';

  @override
  Future<Result<SyncRunResult>> syncNow() async {
    if (_running) {
      return Ok<SyncRunResult>(
        SyncRunResult(
          pushedCount: 0,
          pulledChanges: 0,
          remainingPending: await _outbox.pendingCount(),
          resetCursor: false,
        ),
      );
    }
    _running = true;
    try {
      final pushed = await _pushOutbox();
      final (pulled, reset) = await _pullDeltas();
      _lastError = null;
      await _cache.saveMeta(
        _lastSyncedKey,
        _clock.now().toUtc().toIso8601String(),
      );
      return Ok<SyncRunResult>(
        SyncRunResult(
          pushedCount: pushed,
          pulledChanges: pulled,
          remainingPending: await _outbox.pendingCount(),
          resetCursor: reset,
        ),
      );
    } on DioException catch (e) {
      final f = ErrorMapper.fromDio(e);
      _lastError = f.message;
      return Err<SyncRunResult>(f);
    } on Failure catch (f) {
      _lastError = f.message;
      return Err<SyncRunResult>(f);
    } finally {
      _running = false;
    }
  }

  Future<int> _pushOutbox() async {
    final due = await _outbox.getDueMutations();
    if (due.isEmpty) return 0;

    final batch = due.take(100).toList(growable: false);
    final payload = batch.map((m) => <String, dynamic>{
      'mutationId': m.mutationId,
      'type': m.operation,
      'data': jsonDecode(m.payloadJson),
    }).toList(growable: false);

    final res = await _dio.post<dynamic>(
      '/sync/push',
      data: <String, dynamic>{'mutations': payload},
      options: Options(headers: <String, String>{'Idempotency-Key': _uuid.v4()}),
    );

    final data = LearningDto.asMap(LearningDto.asMap(res.data)['data']);
    final results = LearningDto.asMapList(data['results']);
    final syncedIds = <String>[];
    final byId = <String, int>{for (final m in batch) m.mutationId: m.retryCount};

    const permanentCodes = <String>{
      'NOT_ENROLLED',
      'FORBIDDEN',
      'NOT_FOUND',
      'VALIDATION_ERROR',
      'INVALID_JSON',
      'ALREADY_ENROLLED',
      'ACCOUNT_DISABLED',
    };

    for (final item in results) {
      final id = item['mutationId']?.toString() ?? '';
      final status = item['status']?.toString() ?? '';
      if (id.isEmpty) continue;
      if (status == SyncEnums.pushApplied || status == SyncEnums.pushConflict) {
        syncedIds.add(id);
      } else {
        final err = LearningDto.asMap(item['error']);
        final code = err['code']?.toString().toUpperCase() ?? '';
        final msg = err['message']?.toString() ?? 'Sync failed';
        if (permanentCodes.contains(code) ||
            msg.toLowerCase().contains('enroll in this course')) {
          syncedIds.add(id);
          continue;
        }
        final delay = Backoff.compute(byId[id] ?? 0);
        await _outbox.markFailed(
          mutationId: id,
          nextRetryAtMs: _clock.now().add(delay).millisecondsSinceEpoch,
          errorMessage: msg,
        );
      }
    }
    await _outbox.markSynced(syncedIds);
    return syncedIds.length;
  }

  Future<(int pulled, bool reset)> _pullDeltas() async {
    var cursor = await _localDb.readCursor();
    var reset = false;
    var pulled = 0;

    for (var page = 0; page < 20; page++) {
      try {
        final res = await _dio.get<dynamic>(
          '/sync/pull',
          queryParameters: cursor == null ? null : <String, dynamic>{'cursor': cursor},
        );
        final data = LearningDto.asMap(LearningDto.asMap(res.data)['data']);
        final changes = LearningDto.asMapList(data['changes']);
        final upserts = <Map<String, Object?>>[];
        final deletes = <(String, String)>[];
        for (final ch in changes) {
          final entity = ch['entity']?.toString() ?? '';
          final id = ch['id']?.toString() ?? '';
          if (entity.isEmpty || id.isEmpty) continue;
          if (ch['op'] == SyncEnums.opDelete || ch['record'] == null) {
            deletes.add((entity, id));
          } else {
            upserts.add(_cache.rowFor(entity, id, LearningDto.asMap(ch['record'])));
          }
        }
        final nextCursor = data['cursor']?.toString();
        await _localDb.applySyncBatch(upserts: upserts, deletes: deletes, nextCursor: nextCursor);
        pulled += changes.length;
        cursor = nextCursor;
        if (data['hasMore'] != true) break;
      } on DioException catch (e) {
        if (ErrorMapper.fromDio(e).action == FailureAction.resetCursorAndSync && !reset) {
          reset = true;
          cursor = null;
          await _localDb.applySyncBatch(upserts: const [], deletes: const [], nextCursor: null);
          continue;
        }
        rethrow;
      }
    }
    return (pulled, reset);
  }

  @override
  Future<SyncDiagnostics> getDiagnostics({required bool isOnline, required bool wsConnected}) async {
    final syncedRaw = await _cache.readMeta(_lastSyncedKey);
    return SyncDiagnostics(
      isOnline: isOnline,
      wsConnected: wsConnected,
      pendingCount: await _outbox.pendingCount(),
      cachedEntityCount: await _cache.totalCount(),
      cursor: await _localDb.readCursor(),
      lastSyncedAt: syncedRaw == null ? null : DateTime.tryParse(syncedRaw),
      lastError: _lastError,
    );
  }

  @override
  Future<void> clearLocalCache() => _localDb.db.delete('cached_entities');
}
