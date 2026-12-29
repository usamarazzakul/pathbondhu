import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import '../../core/errors/error_mapper.dart';
import '../../core/errors/result.dart';
import '../../core/storage/sync_queue/outbox_store.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/playback.dart';
import '../../domain/entities/progress.dart';
import '../../domain/repositories/learning_repository.dart';
import '../datasources/learning_local_reader.dart';
import '../datasources/local_cache_store.dart';
import '../models/learning_dto.dart';
import '../models/sync_enums.dart';

/// Cache-first learning repository writing offline mutations to SQLite outbox.
final class LearningRepositoryImpl implements LearningRepository {
  LearningRepositoryImpl({
    required this._dio,
    required LocalCacheStore cache,
    required OutboxStore outbox,
    required this._clock,
    Uuid? uuid,
  }) : _cache = cache,
       _outbox = outbox,
       _uuid = uuid ?? const Uuid(),
       _reader = LearningLocalReader(cache, outbox);

  final Dio _dio;
  final LocalCacheStore _cache;
  final OutboxStore _outbox;
  final Clock _clock;
  final Uuid _uuid;
  final LearningLocalReader _reader;

  @override
  Future<Result<List<EnrolledCourseItem>>> loadMyCourses({bool refresh = false}) async {
    if (refresh) {
      try {
        final res = await _dio.get<dynamic>('/me/courses');
        for (final item in LearningDto.asMapList(LearningDto.asMap(res.data)['data'])) {
          final courseJson = LearningDto.asMap(item['course']);
          final cid = courseJson['id']?.toString() ?? '';
          if (cid.isEmpty) continue;
          await _cache.put(SyncEnums.entityCourse, cid, courseJson);
          await _cache.put(LearningLocalReader.myCourseType, cid, item);
        }
      } on DioException catch (e) {
        final cached = await _reader.buildEnrolledItems();
        if (cached.isNotEmpty) return Ok<List<EnrolledCourseItem>>(cached);
        return Err<List<EnrolledCourseItem>>(ErrorMapper.fromDio(e));
      }
    }
    return Ok<List<EnrolledCourseItem>>(await _reader.buildEnrolledItems());
  }

  @override
  Future<Result<List<CourseEntity>>> loadCatalog({String query = '', bool refresh = false}) async {
    if (refresh) {
      try {
        final res = await _dio.get<dynamic>(
          '/courses',
          queryParameters: query.trim().isEmpty ? null : <String, dynamic>{'q': query.trim()},
        );
        final list = LearningDto.asMapList(LearningDto.asMap(res.data)['data']);
        await _cache.putMany(
          SyncEnums.entityCourse,
          list.map((m) => (m['id']?.toString() ?? '', m)).where((e) => e.$1.isNotEmpty),
        );
      } on DioException catch (e) {
        final local = await _reader.catalogFromCache(query);
        if (local.isNotEmpty) return Ok<List<CourseEntity>>(local);
        return Err<List<CourseEntity>>(ErrorMapper.fromDio(e));
      }
    }
    return Ok<List<CourseEntity>>(await _reader.catalogFromCache(query));
  }

  @override
  Future<Result<CourseEntity>> loadCourseDetail(String courseId, {bool refresh = false}) async {
    if (refresh) {
      try {
        final res = await _dio.get<dynamic>('/courses/$courseId');
        await _cache.put(SyncEnums.entityCourse, courseId, LearningDto.asMap(LearningDto.asMap(res.data)['data']));
      } on DioException catch (e) {
        if (await _cache.getOne(SyncEnums.entityCourse, courseId) == null) {
          return Err<CourseEntity>(ErrorMapper.fromDio(e));
        }
      }
    }
    final cached = await _cache.getOne(SyncEnums.entityCourse, courseId);
    if (cached == null) return Err<CourseEntity>(ErrorMapper.fromResponse(statusCode: 404, body: null));
    final bm = await _cache.getOne(SyncEnums.entityBookmark, courseId);
    return Ok<CourseEntity>(LearningDto.parseCourse(cached).copyWith(isBookmarked: bm != null));
  }

  @override
  Future<Result<List<LessonEntity>>> loadCourseLessons(String courseId, {bool refresh = false}) async {
    if (refresh) {
      try {
        final res = await _dio.get<dynamic>('/courses/$courseId/lessons');
        final list = LearningDto.asMapList(LearningDto.asMap(res.data)['data']);
        await _cache.putMany(
          SyncEnums.entityLesson,
          list.map((m) => (m['id']?.toString() ?? '', m)).where((e) => e.$1.isNotEmpty),
        );
      } on DioException catch (e) {
        final local = await _reader.lessonsFromCache(courseId);
        if (local.isNotEmpty) return Ok<List<LessonEntity>>(local);
        return Err<List<LessonEntity>>(ErrorMapper.fromDio(e));
      }
    }
    return Ok<List<LessonEntity>>(await _reader.lessonsFromCache(courseId));
  }

  @override
  Future<Result<Map<String, LessonProgress>>> loadCourseProgressMap(String courseId) async {
    final pendingIds = (await _outbox.getDueMutations()).map((m) => m.entityId).toSet();
    final rows = await _cache.getAll(SyncEnums.entityProgress);
    final map = <String, LessonProgress>{
      for (final raw in rows)
        (raw['lessonId']?.toString() ?? ''): LearningDto.parseProgress(
          raw,
          isPendingSync: pendingIds.contains(raw['lessonId']?.toString()),
        ),
    }..remove('');
    return Ok<Map<String, LessonProgress>>(map);
  }

  @override
  Future<Result<LessonProgress>> saveLessonProgress({
    required String lessonId,
    required int positionSeconds,
    required bool completed,
  }) async {
    final now = _clock.now().toUtc();
    final existingRaw = await _cache.getOne(SyncEnums.entityProgress, lessonId);
    final existing = existingRaw == null ? null : LearningDto.parseProgress(existingRaw);
    final next = LessonProgress(
      id: existing?.id ?? _uuid.v4(),
      lessonId: lessonId,
      positionSeconds: positionSeconds,
      status: completed ? SyncEnums.progressCompleted : SyncEnums.progressInProgress,
      rev: existing?.rev ?? 0,
      clientUpdatedAt: now,
      updatedAt: now,
      isPendingSync: true,
    );
    await _cache.put(SyncEnums.entityProgress, lessonId, LearningDto.progressToJson(next));
    await _outbox.enqueue(
      entityType: SyncEnums.entityProgress,
      entityId: lessonId,
      operation: SyncEnums.mutProgressUpsert,
      payloadJson: jsonEncode(<String, dynamic>{
        'lessonId': lessonId,
        'positionSeconds': positionSeconds,
        'completed': completed,
        'clientUpdatedAt': now.toIso8601String(),
      }),
    );
    return Ok<LessonProgress>(next);
  }

  @override
  Future<Result<bool>> toggleBookmark(String courseId) async {
    final adding = await _cache.getOne(SyncEnums.entityBookmark, courseId) == null;
    if (adding) {
      await _cache.put(SyncEnums.entityBookmark, courseId, <String, dynamic>{'id': _uuid.v4(), 'courseId': courseId});
    } else {
      await _cache.deleteOne(SyncEnums.entityBookmark, courseId);
    }
    await _outbox.enqueue(
      entityType: SyncEnums.entityBookmark,
      entityId: courseId,
      operation: adding ? SyncEnums.mutBookmarkCreate : SyncEnums.mutBookmarkDelete,
      payloadJson: jsonEncode(<String, dynamic>{'courseId': courseId}),
    );
    return Ok<bool>(adding);
  }

  @override
  Future<Result<void>> enrollInCourse(String courseId) async {
    try {
      await _dio.post<dynamic>('/courses/$courseId/enroll');
      final detail = await loadCourseDetail(courseId, refresh: true);
      if (detail case Ok<CourseEntity>(:final value)) {
        await _cache.put(LearningLocalReader.myCourseType, courseId, <String, dynamic>{
          'course': courseSnapshotJson(value),
          'percent': 0,
        });
      }
      return const Ok<void>(null);
    } on DioException catch (e) {
      return Err<void>(ErrorMapper.fromDio(e));
    }
  }

  @override
  Future<Result<List<NoteEntity>>> loadLessonNotes(String lessonId) async {
    final rows = await _cache.getAll(SyncEnums.entityNote);
    final pendingIds = (await _outbox.getDueMutations()).map((m) => m.entityId).toSet();
    final notes = rows
        .map((r) => LearningDto.parseNote(r, isPendingSync: pendingIds.contains(r['id'])))
        .where((n) => n.lessonId == lessonId)
        .toList(growable: false)
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return Ok<List<NoteEntity>>(notes);
  }

  @override
  Future<Result<NoteEntity>> saveNote({required String lessonId, required String body, int? atSeconds}) async {
    final now = _clock.now().toUtc();
    final note = NoteEntity(
      id: _uuid.v4(),
      lessonId: lessonId,
      body: body.trim(),
      atSeconds: atSeconds,
      rev: 0,
      createdAt: now,
      updatedAt: now,
      isPendingSync: true,
    );
    await _cache.put(SyncEnums.entityNote, note.id, LearningDto.noteToJson(note));
    await _outbox.enqueue(
      entityType: SyncEnums.entityNote,
      entityId: note.id,
      operation: SyncEnums.mutNoteUpsert,
      payloadJson: jsonEncode(<String, dynamic>{
        'id': note.id,
        'lessonId': lessonId,
        'body': note.body,
        'atSeconds': ?atSeconds,
      }),
    );
    return Ok<NoteEntity>(note);
  }

  @override
  Future<Result<void>> deleteNote(String noteId) async {
    await _cache.deleteOne(SyncEnums.entityNote, noteId);
    await _outbox.enqueue(
      entityType: SyncEnums.entityNote,
      entityId: noteId,
      operation: SyncEnums.mutNoteDelete,
      payloadJson: jsonEncode(<String, dynamic>{'id': noteId}),
    );
    return const Ok<void>(null);
  }

  @override
  Future<Result<LessonPlayback>> loadLessonPlayback(String lessonId) async {
    try {
      final res = await _dio.get<dynamic>('/lessons/$lessonId/playback');
      final data = LearningDto.asMap(LearningDto.asMap(res.data)['data']);
      return Ok<LessonPlayback>(LearningDto.parsePlayback(data));
    } on DioException catch (e) {
      return Err<LessonPlayback>(ErrorMapper.fromDio(e));
    }
  }
}
