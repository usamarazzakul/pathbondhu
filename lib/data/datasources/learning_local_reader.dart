import '../../core/storage/sync_queue/outbox_store.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/playback.dart';
import '../../domain/entities/progress.dart';
import '../datasources/local_cache_store.dart';
import '../models/learning_dto.dart';
import '../models/sync_enums.dart';

/// Reads cached courses/lessons/progress and computes local-first UI aggregates.
final class LearningLocalReader {
  LearningLocalReader(this._cache, this._outbox);

  final LocalCacheStore _cache;
  final OutboxStore _outbox;

  static const String myCourseType = 'my_course';

  Future<List<EnrolledCourseItem>> buildEnrolledItems() async {
    final myRows = await _cache.getAll(myCourseType);
    final progressRows = await _cache.getAll(SyncEnums.entityProgress);
    final pendingIds = (await _outbox.getDueMutations())
        .map((m) => m.entityId)
        .toSet();
    final progressByLesson = <String, LessonProgress>{
      for (final p in progressRows.map(LearningDto.parseProgress)) p.lessonId: p,
    };
    final allLessonRows = (await _cache.getAll(SyncEnums.entityLesson))
        .map(LearningDto.parseLesson)
        .toList(growable: false);

    final items = <EnrolledCourseItem>[];
    for (final row in myRows) {
      final course = LearningDto.parseCourse(LearningDto.asMap(row['course']));
      final lessons = allLessonRows
          .where((l) => l.courseId == course.id)
          .toList(growable: false)
        ..sort((a, b) => a.position.compareTo(b.position));
      final done = lessons
          .where((l) => progressByLesson[l.id]?.isCompleted ?? false)
          .length;
      final serverPercent = (row['percent'] as num?)?.toInt() ?? 0;
      final total = lessons.isNotEmpty ? lessons.length : course.lessonCount;
      final derivedDone =
          lessons.isNotEmpty ? done : ((serverPercent / 100) * total).round();
      final pending = lessons.any((l) => pendingIds.contains(l.id)) ||
          pendingIds.contains(course.id);

      LessonEntity? resume;
      DateTime? latestAt;
      for (final l in lessons) {
        final p = progressByLesson[l.id];
        if (p == null || p.isCompleted) continue;
        if (p.positionSeconds > 0 &&
            (latestAt == null || p.clientUpdatedAt.isAfter(latestAt))) {
          latestAt = p.clientUpdatedAt;
          resume = l;
        }
      }
      if (resume == null) {
        for (final l in lessons) {
          if (!(progressByLesson[l.id]?.isCompleted ?? false)) {
            resume = l;
            break;
          }
        }
      }
      resume ??= lessons.isNotEmpty ? lessons.first : null;
      items.add(
        EnrolledCourseItem(
          course: course.copyWith(isEnrolled: true),
          completedLessons: derivedDone,
          totalLessons: total,
          hasPendingSync: pending,
          lastLessonId: resume?.id,
          lastLessonTitle: resume?.title,
          lastPositionSeconds: resume == null
              ? 0
              : (progressByLesson[resume.id]?.positionSeconds ?? 0),
        ),
      );
    }
    return items;
  }

  Future<List<CourseEntity>> catalogFromCache(
    String query, {
    CatalogSort sort = CatalogSort.popular,
  }) async {
    final rows = await _cache.getAll(SyncEnums.entityCourse);
    final bookmarks = (await _cache.getAll(SyncEnums.entityBookmark))
        .map((m) => m['courseId']?.toString() ?? '')
        .toSet();
    final q = query.trim().toLowerCase();
    final filtered = rows
        .map(LearningDto.parseCourse)
        .map((c) => c.copyWith(isBookmarked: bookmarks.contains(c.id)))
        .where(
          (c) =>
              q.isEmpty ||
              c.title.toLowerCase().contains(q) ||
              c.category.toLowerCase().contains(q),
        )
        .toList();
    return sortCourses(filtered, sort);
  }

  Future<List<LessonEntity>> lessonsFromCache(String courseId) async =>
      (await _cache.getAll(SyncEnums.entityLesson))
          .map(LearningDto.parseLesson)
          .where((l) => l.courseId == courseId)
          .toList(growable: false)
        ..sort((a, b) => a.position.compareTo(b.position));
}

/// Deterministically sorts courses (tie-breaking on `id` so cache reads never shuffle).
List<CourseEntity> sortCourses(List<CourseEntity> list, CatalogSort sort) {
  final copy = List<CourseEntity>.of(list);
  copy.sort((a, b) {
    final cmp = switch (sort) {
      CatalogSort.popular => b.studentCount.compareTo(a.studentCount),
      CatalogSort.highestRated =>
        (b.ratingAverage ?? -1).compareTo(a.ratingAverage ?? -1),
      CatalogSort.newest => b.createdAt.compareTo(a.createdAt),
      CatalogSort.titleAZ =>
        a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      CatalogSort.priceLowHigh => a.price.compareTo(b.price),
    };
    if (cmp != 0) return cmp;
    final titleCmp = a.title.toLowerCase().compareTo(b.title.toLowerCase());
    return titleCmp != 0 ? titleCmp : a.id.compareTo(b.id);
  });
  return copy;
}

/// Encodes CourseEntity back to JSON when recording a local enrollment snapshot.
Map<String, dynamic> courseSnapshotJson(CourseEntity v) => <String, dynamic>{
  'id': v.id,
  'title': v.title,
  'description': v.description,
  'category': v.category,
  'level': v.level,
  'status': v.status,
  'thumbnailUrl': v.thumbnailUrl,
  'instructorId': v.instructorId,
  'instructorName': v.instructorName,
  'lessonCount': v.lessonCount,
  'studentCount': v.studentCount,
  'isEnrolled': true,
  'isBookmarked': v.isBookmarked,
  'price': v.price,
  'ratingAverage': v.ratingAverage,
  'ratingCount': v.ratingCount,
  'rev': v.rev,
  'createdAt': v.createdAt.toUtc().toIso8601String(),
  'updatedAt': v.updatedAt.toUtc().toIso8601String(),
};
