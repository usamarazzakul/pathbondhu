import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathbondhu/core/errors/result.dart';
import 'package:pathbondhu/core/storage/local_database.dart';
import 'package:pathbondhu/core/storage/sync_queue/outbox_store.dart';
import 'package:pathbondhu/data/datasources/local_cache_store.dart';
import 'package:pathbondhu/data/models/sync_enums.dart';
import 'package:pathbondhu/data/repositories/sync_repository_impl.dart';
import 'package:pathbondhu/domain/entities/progress.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

typedef _Handler = ResponseBody Function(RequestOptions options);

final class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final _Handler handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Map<String, dynamic> body, {int status = 200}) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: const <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late LocalDatabase localDb;
  late LocalCacheStore cache;
  late OutboxStore outbox;
  late Clock fixedClock;

  setUp(() async {
    fixedClock = Clock.fixed(DateTime.utc(2026, 12, 29, 6, 0));
    localDb = await LocalDatabase.open(overridePath: inMemoryDatabasePath);
    cache = LocalCacheStore(localDb, fixedClock);
    outbox = OutboxStore(localDb, fixedClock);
  });

  tearDown(() async {
    await localDb.close();
  });

  SyncRepositoryImpl buildRepo(_Handler handler) {
    final dio = Dio(BaseOptions(baseUrl: 'https://test.local'))
      ..httpClientAdapter = _FakeAdapter(handler);
    return SyncRepositoryImpl(
      dio: dio,
      localDb: localDb,
      cache: cache,
      outbox: outbox,
      clock: fixedClock,
    );
  }

  test('drops permanent server rejections and retries transient failures', () async {
    await outbox.enqueue(
      mutationId: 'm-perm',
      entityType: SyncEnums.entityProgress,
      entityId: 'l-1',
      operation: SyncEnums.mutProgressUpsert,
      payloadJson: jsonEncode(<String, dynamic>{'lessonId': 'l-1', 'positionSeconds': 10}),
    );
    await outbox.enqueue(
      mutationId: 'm-trans',
      entityType: SyncEnums.entityNote,
      entityId: 'n-1',
      operation: SyncEnums.mutNoteUpsert,
      payloadJson: jsonEncode(<String, dynamic>{'id': 'n-1', 'lessonId': 'l-2', 'body': 'hi'}),
    );

    final repo = buildRepo((opts) {
      if (opts.path == '/sync/push') {
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'data': <String, dynamic>{
            'results': <Map<String, dynamic>>[
              <String, dynamic>{
                'mutationId': 'm-perm',
                'status': SyncEnums.pushError,
                'error': <String, dynamic>{
                  'code': 'NOT_ENROLLED',
                  'message': 'Enroll in this course first',
                },
              },
              <String, dynamic>{
                'mutationId': 'm-trans',
                'status': SyncEnums.pushError,
                'error': <String, dynamic>{
                  'code': 'INTERNAL_ERROR',
                  'message': 'Temporary server issue',
                },
              },
            ],
          },
        });
      }
      return _jsonResponse(<String, dynamic>{
        'success': true,
        'data': <String, dynamic>{
          'changes': const <Map<String, dynamic>>[],
          'cursor': 'c-1',
          'hasMore': false,
        },
      });
    });

    final result = await repo.syncNow();
    expect(result, isA<Ok<SyncRunResult>>());
    final value = (result as Ok<SyncRunResult>).value;
    expect(value.pushedCount, 1); // permanent error removed cleanly
    expect(value.remainingPending, 1); // transient stays queued for backoff retry
    expect(await outbox.pendingCount(), 1);
    expect(await outbox.getDueMutations(), isEmpty); // delayed until nextRetryAtMs
  });

  test('INVALID_CURSOR clears cursor and re-pulls from scratch once', () async {
    await localDb.applySyncBatch(
      upserts: const <Map<String, Object?>>[],
      deletes: const <(String, String)>[],
      nextCursor: 'stale-cursor',
    );
    var calls = 0;

    final repo = buildRepo((opts) {
      calls++;
      if (calls == 1) {
        return _jsonResponse(
          <String, dynamic>{
            'success': false,
            'error': <String, dynamic>{
              'code': 'INVALID_CURSOR',
              'message': 'Cursor expired',
            },
          },
          status: 400,
        );
      }
      expect(opts.queryParameters['cursor'], isNull);
      return _jsonResponse(<String, dynamic>{
        'success': true,
        'data': <String, dynamic>{
          'changes': <Map<String, dynamic>>[
            <String, dynamic>{
              'entity': SyncEnums.entityNote,
              'id': 'n-fresh',
              'op': SyncEnums.opUpsert,
              'record': <String, dynamic>{
                'id': 'n-fresh',
                'lessonId': 'l-1',
                'body': 'Fresh note',
                'rev': 1,
                'createdAt': '2026-12-29T06:00:00Z',
                'updatedAt': '2026-12-29T06:00:00Z',
              },
            },
          ],
          'cursor': 'fresh-cursor',
          'hasMore': false,
        },
      });
    });

    final result = await repo.syncNow();
    expect(result, isA<Ok<SyncRunResult>>());
    final value = (result as Ok<SyncRunResult>).value;
    expect(value.resetCursor, isTrue);
    expect(value.pulledChanges, 1);
    expect(await localDb.readCursor(), 'fresh-cursor');
    expect((await cache.getOne(SyncEnums.entityNote, 'n-fresh'))?['body'], 'Fresh note');
  });
}
