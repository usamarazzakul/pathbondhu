import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../clock_provider.dart';
import '../local_database.dart';
import 'outbox_models.dart';

/// Persistent FIFO outbox queue backed by SQLite (`sqflite`).
/// Re-emits queue count via a broadcast stream after every committed change.
final class OutboxStore {
  OutboxStore(this._localDb, this._clock, {Uuid? uuid})
    : _uuid = uuid ?? const Uuid();

  final LocalDatabase _localDb;
  final Clock _clock;
  final Uuid _uuid;
  final StreamController<int> _countController =
      StreamController<int>.broadcast();

  Stream<int> get pendingCountStream => _countController.stream;

  /// Enqueues a mutation with a device-generated UUID `mutationId` (or caller id).
  /// Duplicate `mutationId` entries are ignored so retries stay idempotent.
  Future<OutboxMutation> enqueue({
    required String entityType,
    required String entityId,
    required String operation,
    required String payloadJson,
    String? mutationId,
  }) async {
    final mutation = OutboxMutation(
      mutationId: mutationId ?? _uuid.v4(),
      entityType: entityType,
      entityId: entityId,
      operation: operation,
      payloadJson: payloadJson,
      status: SyncItemStatus.pending,
      retryCount: 0,
      nextRetryAtMs: 0,
      createdAtMs: _clock.now().millisecondsSinceEpoch,
    );
    await _localDb.db.insert(
      'outbox_mutations',
      mutation.toRow(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    await _emitCount();
    return mutation;
  }

  /// Returns mutations ready to push in FIFO creation order.
  Future<List<OutboxMutation>> getDueMutations({int? nowMs}) async {
    final current = nowMs ?? _clock.now().millisecondsSinceEpoch;
    final rows = await _db.query(
      'outbox_mutations',
      where: "status != 'syncing' AND next_retry_at_ms <= ?",
      whereArgs: <Object?>[current],
      orderBy: 'created_at_ms ASC',
    );
    return rows.map(OutboxMutation.fromRow).toList(growable: false);
  }

  /// Marks mutations as confirmed synced and deletes them from the queue.
  Future<void> markSynced(List<String> mutationIds) async {
    if (mutationIds.isEmpty) return;
    await _db.transaction((txn) async {
      final batch = txn.batch();
      for (final id in mutationIds) {
        batch.delete(
          'outbox_mutations',
          where: 'mutation_id = ?',
          whereArgs: <Object?>[id],
        );
      }
      await batch.commit(noResult: true);
    });
    await _emitCount();
  }

  /// Records a retryable failure with next scheduled backoff timestamp.
  Future<void> markFailed({
    required String mutationId,
    required int nextRetryAtMs,
    required String errorMessage,
  }) async {
    await _db.rawUpdate(
      '''
      UPDATE outbox_mutations
      SET status = ?, retry_count = retry_count + 1,
          next_retry_at_ms = ?, last_error = ?
      WHERE mutation_id = ?
      ''',
      <Object?>[SyncItemStatus.failed.name, nextRetryAtMs, errorMessage, mutationId],
    );
    await _emitCount();
  }

  Future<int> pendingCount() async {
    final result = await _db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM outbox_mutations',
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> _emitCount() async {
    if (!_countController.isClosed) {
      _countController.add(await pendingCount());
    }
  }

  Database get _db => _localDb.db;

  Future<void> dispose() => _countController.close();
}

final Provider<OutboxStore> outboxStoreProvider = Provider<OutboxStore>((ref) {
  final store = OutboxStore(
    ref.watch(localDatabaseProvider),
    ref.watch(clockProvider),
  );
  ref.onDispose(() => unawaited(store.dispose()));
  return store;
});
