import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathbondhu/core/storage/local_database.dart';
import 'package:pathbondhu/core/storage/sync_queue/outbox_models.dart';
import 'package:pathbondhu/core/storage/sync_queue/outbox_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late LocalDatabase localDb;
  late OutboxStore outbox;
  var fakeNow = DateTime.utc(2026, 12, 28, 16);

  setUp(() async {
    fakeNow = DateTime.utc(2026, 12, 28, 16);
    localDb = await LocalDatabase.open(overridePath: inMemoryDatabasePath);
    outbox = OutboxStore(localDb, Clock(() => fakeNow));
  });

  tearDown(() async {
    await outbox.dispose();
    await localDb.close();
  });

  test('enqueues FIFO and deduplicates matching mutationId', () async {
    await outbox.enqueue(
      mutationId: 'm-1',
      entityType: 'progress',
      entityId: 'lesson-1',
      operation: 'upsert',
      payloadJson: '{"position":30}',
    );
    fakeNow = fakeNow.add(const Duration(seconds: 5));
    await outbox.enqueue(
      mutationId: 'm-2',
      entityType: 'progress',
      entityId: 'lesson-2',
      operation: 'upsert',
      payloadJson: '{"position":60}',
    );
    // Duplicate id must be ignored.
    await outbox.enqueue(
      mutationId: 'm-1',
      entityType: 'progress',
      entityId: 'lesson-1',
      operation: 'upsert',
      payloadJson: '{"position":999}',
    );

    final due = await outbox.getDueMutations();
    expect(due.length, 2);
    expect(due.first.mutationId, 'm-1');
    expect(due.first.payloadJson, '{"position":30}');
    expect(due.last.mutationId, 'm-2');
    expect(await outbox.pendingCount(), 2);
  });

  test('marks failed with backoff and respects nextRetryAtMs', () async {
    await outbox.enqueue(
      mutationId: 'm-fail',
      entityType: 'progress',
      entityId: 'lesson-1',
      operation: 'upsert',
      payloadJson: '{}',
    );
    final retryAt = fakeNow.add(const Duration(seconds: 10)).millisecondsSinceEpoch;
    await outbox.markFailed(
      mutationId: 'm-fail',
      nextRetryAtMs: retryAt,
      errorMessage: 'offline',
    );

    expect(await outbox.getDueMutations(nowMs: fakeNow.millisecondsSinceEpoch), isEmpty);

    final later = await outbox.getDueMutations(nowMs: retryAt);
    expect(later.length, 1);
    expect(later.first.status, SyncItemStatus.failed);
    expect(later.first.retryCount, 1);
    expect(later.first.lastError, 'offline');
  });

  test('applies sync batch + cursor atomically and wipes on logout', () async {
    await localDb.applySyncBatch(
      upserts: <Map<String, Object?>>[
        <String, Object?>{
          'entity_type': 'course',
          'entity_id': 'c-1',
          'payload_json': '{"title":"Dart"}',
          'updated_at_ms': 100,
        },
      ],
      deletes: const <(String, String)>[],
      nextCursor: 'cursor-1',
    );
    await outbox.enqueue(
      mutationId: 'm-logout',
      entityType: 'note',
      entityId: 'n-1',
      operation: 'upsert',
      payloadJson: '{}',
    );

    expect(await localDb.readCursor(), 'cursor-1');
    expect(await outbox.pendingCount(), 1);

    await localDb.applySyncBatch(
      upserts: const <Map<String, Object?>>[],
      deletes: const <(String, String)>[('course', 'c-1')],
      nextCursor: 'cursor-2',
    );
    expect(await localDb.readCursor(), 'cursor-2');
    final rows = await localDb.db.query('cached_entities');
    expect(rows, isEmpty);

    await localDb.clearAllUserData();
    expect(await localDb.readCursor(), isNull);
    expect(await outbox.pendingCount(), 0);
  });

  test('markSynced removes confirmed items', () async {
    await outbox.enqueue(
      mutationId: 'm-ok',
      entityType: 'progress',
      entityId: 'l-1',
      operation: 'upsert',
      payloadJson: '{}',
    );
    await outbox.markSynced(const <String>['m-ok']);
    expect(await outbox.pendingCount(), 0);
  });
}
