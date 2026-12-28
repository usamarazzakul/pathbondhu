import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../constants.dart';

/// Opens and manages the local SQLite database used for offline caching,
/// sync cursors, and the durable outbox mutation queue.
final class LocalDatabase {
  LocalDatabase(this._db);

  final Database _db;

  Database get db => _db;

  static Future<LocalDatabase> open({String? overridePath}) async {
    final path = overridePath ??
        p.join(await getDatabasesPath(), AppConstants.dbFileName);
    final database = await openDatabase(
      path,
      version: AppConstants.dbVersion,
      onCreate: _onCreate,
    );
    return LocalDatabase(database);
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE sync_meta (
        meta_key TEXT PRIMARY KEY,
        meta_value TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE cached_entities (
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        updated_at_ms INTEGER NOT NULL,
        PRIMARY KEY (entity_type, entity_id)
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_cached_entities_type
      ON cached_entities (entity_type, updated_at_ms DESC)
    ''');
    await db.execute('''
      CREATE TABLE outbox_mutations (
        mutation_id TEXT PRIMARY KEY,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        operation TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        status TEXT NOT NULL,
        retry_count INTEGER NOT NULL DEFAULT 0,
        next_retry_at_ms INTEGER NOT NULL DEFAULT 0,
        last_error TEXT,
        created_at_ms INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_outbox_status_created
      ON outbox_mutations (status, created_at_ms ASC)
    ''');
  }

  /// Reads the saved sync cursor (belongs to one logged-in user).
  Future<String?> readCursor() async {
    final rows = await _db.query(
      'sync_meta',
      columns: <String>['meta_value'],
      where: 'meta_key = ?',
      whereArgs: <Object?>['sync_cursor'],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['meta_value'] as String?;
  }

  /// Applies pulled entities and saves the new cursor in ONE atomic transaction.
  Future<void> applySyncBatch({
    required List<Map<String, Object?>> upserts,
    required List<(String entityType, String entityId)> deletes,
    required String? nextCursor,
  }) async {
    await _db.transaction((txn) async {
      final batch = txn.batch();
      for (final row in upserts) {
        batch.insert(
          'cached_entities',
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final (type, id) in deletes) {
        batch.delete(
          'cached_entities',
          where: 'entity_type = ? AND entity_id = ?',
          whereArgs: <Object?>[type, id],
        );
      }
      if (nextCursor != null) {
        batch.insert(
          'sync_meta',
          <String, Object?>{
            'meta_key': 'sync_cursor',
            'meta_value': nextCursor,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      } else {
        batch.delete(
          'sync_meta',
          where: 'meta_key = ?',
          whereArgs: <Object?>['sync_cursor'],
        );
      }
      await batch.commit(noResult: true);
    });
  }

  /// Wipes all user-scoped local rows on logout (cursor belongs to one user).
  Future<void> clearAllUserData() async {
    await _db.transaction((txn) async {
      await txn.delete('sync_meta');
      await txn.delete('cached_entities');
      await txn.delete('outbox_mutations');
    });
  }

  Future<void> close() => _db.close();
}

/// Throwing DI seam overridden once inside `bootstrap()` before `runApp`.
final Provider<LocalDatabase> localDatabaseProvider = Provider<LocalDatabase>(
  (ref) => throw UnimplementedError(
    'Override localDatabaseProvider in bootstrap() before runApp.',
  ),
);
