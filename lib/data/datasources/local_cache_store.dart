import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/storage/local_database.dart';

/// Thin JSON-backed entity cache built on `LocalDatabase.cached_entities`.
/// Guarantees offline-first reads across restarts without schema churn.
final class LocalCacheStore {
  LocalCacheStore(this._localDb, this._clock);

  final LocalDatabase _localDb;
  final Clock _clock;

  Future<void> put(
    String entityType,
    String entityId,
    Map<String, dynamic> json,
  ) async {
    await _localDb.db.insert(
      'cached_entities',
      rowFor(entityType, entityId, json),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> putMany(
    String entityType,
    Iterable<(String id, Map<String, dynamic> json)> entries,
  ) async {
    await _localDb.db.transaction((txn) async {
      final batch = txn.batch();
      for (final (id, json) in entries) {
        batch.insert(
          'cached_entities',
          rowFor(entityType, id, json),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Map<String, Object?> rowFor(
    String entityType,
    String entityId,
    Map<String, dynamic> json,
  ) => <String, Object?>{
    'entity_type': entityType,
    'entity_id': entityId,
    'payload_json': jsonEncode(json),
    'updated_at_ms': _clock.now().millisecondsSinceEpoch,
  };

  Future<Map<String, dynamic>?> getOne(
    String entityType,
    String entityId,
  ) async {
    final rows = await _localDb.db.query(
      'cached_entities',
      columns: const <String>['payload_json'],
      where: 'entity_type = ? AND entity_id = ?',
      whereArgs: <Object?>[entityType, entityId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _decode(rows.first['payload_json'] as String);
  }

  Future<List<Map<String, dynamic>>> getAll(String entityType) async {
    final rows = await _localDb.db.query(
      'cached_entities',
      columns: const <String>['payload_json'],
      where: 'entity_type = ?',
      whereArgs: <Object?>[entityType],
      orderBy: 'updated_at_ms DESC',
    );
    return rows
        .map((r) => _decode(r['payload_json'] as String))
        .whereType<Map<String, dynamic>>()
        .toList(growable: false);
  }

  Future<void> deleteOne(String entityType, String entityId) async {
    await _localDb.db.delete(
      'cached_entities',
      where: 'entity_type = ? AND entity_id = ?',
      whereArgs: <Object?>[entityType, entityId],
    );
  }

  Future<int> totalCount() async {
    final res = await _localDb.db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM cached_entities',
    );
    return Sqflite.firstIntValue(res) ?? 0;
  }

  Future<void> saveMeta(String key, String value) async {
    await _localDb.db.insert(
      'sync_meta',
      <String, Object?>{'meta_key': key, 'meta_value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> readMeta(String key) async {
    final rows = await _localDb.db.query(
      'sync_meta',
      columns: const <String>['meta_value'],
      where: 'meta_key = ?',
      whereArgs: <Object?>[key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['meta_value'] as String?;
  }

  Map<String, dynamic>? _decode(String raw) {
    try {
      final value = jsonDecode(raw);
      return value is Map<Object?, Object?>
          ? value.map((k, v) => MapEntry(k.toString(), v))
          : null;
    } on FormatException {
      return null;
    }
  }
}
