import '../../domain/entities/course.dart';
import '../../domain/entities/playback.dart';
import '../../domain/entities/progress.dart';

/// Maps LMS API `Course`, `Lesson`, `Progress`, and `Note` JSON payloads.
abstract final class LearningDto {
  static CourseEntity parseCourse(Map<String, dynamic> json) => CourseEntity(
    id: _s(json['id']),
    title: _s(json['title']),
    description: _s(json['description']),
    category: _s(json['category'], fallback: 'General'),
    level: _s(json['level'], fallback: 'beginner'),
    status: _s(json['status'], fallback: 'published'),
    thumbnailUrl: json['thumbnailUrl'] as String?,
    instructorId: _s(json['instructorId']),
    instructorName: _s(json['instructorName']),
    lessonCount: _i(json['lessonCount']),
    studentCount: _i(json['studentCount']),
    isEnrolled: json['isEnrolled'] as bool? ?? false,
    isBookmarked: json['isBookmarked'] as bool? ?? false,
    price: _i(json['price']),
    ratingAverage: (json['ratingAverage'] as num?)?.toDouble(),
    ratingCount: _i(json['ratingCount']),
    rev: _i(json['rev']),
    createdAt: _dt(json['createdAt']),
    updatedAt: _dt(json['updatedAt']),
  );

  static LessonEntity parseLesson(Map<String, dynamic> json) => LessonEntity(
    id: _s(json['id']),
    courseId: _s(json['courseId']),
    title: _s(json['title']),
    type: _s(json['type'], fallback: 'article'),
    content: json['content'] as String?,
    mediaId: json['mediaId'] as String?,
    durationSeconds: (json['durationSeconds'] as num?)?.toInt(),
    position: _i(json['position']),
    isPreview: json['isPreview'] as bool? ?? false,
    isLocked: json['isLocked'] as bool? ?? false,
    rev: _i(json['rev']),
    createdAt: _dt(json['createdAt']),
    updatedAt: _dt(json['updatedAt']),
  );

  static LessonProgress parseProgress(
    Map<String, dynamic> json, {
    bool isPendingSync = false,
  }) => LessonProgress(
    id: _s(json['id']),
    lessonId: _s(json['lessonId']),
    positionSeconds: _i(json['positionSeconds']),
    status: _s(json['status'], fallback: 'in_progress'),
    rev: _i(json['rev']),
    clientUpdatedAt: _dt(json['clientUpdatedAt']),
    updatedAt: _dt(json['updatedAt']),
    isPendingSync: isPendingSync,
  );

  static Map<String, dynamic> progressToJson(LessonProgress p) =>
      <String, dynamic>{
        'id': p.id,
        'lessonId': p.lessonId,
        'positionSeconds': p.positionSeconds,
        'status': p.status,
        'rev': p.rev,
        'clientUpdatedAt': p.clientUpdatedAt.toUtc().toIso8601String(),
        'updatedAt': p.updatedAt.toUtc().toIso8601String(),
      };

  static NoteEntity parseNote(
    Map<String, dynamic> json, {
    bool isPendingSync = false,
  }) => NoteEntity(
    id: _s(json['id']),
    lessonId: _s(json['lessonId']),
    body: _s(json['body']),
    atSeconds: (json['atSeconds'] as num?)?.toInt(),
    rev: _i(json['rev']),
    createdAt: _dt(json['createdAt']),
    updatedAt: _dt(json['updatedAt']),
    isPendingSync: isPendingSync,
  );

  static Map<String, dynamic> noteToJson(NoteEntity n) => <String, dynamic>{
    'id': n.id,
    'lessonId': n.lessonId,
    'body': n.body,
    'atSeconds': n.atSeconds,
    'rev': n.rev,
    'createdAt': n.createdAt.toUtc().toIso8601String(),
    'updatedAt': n.updatedAt.toUtc().toIso8601String(),
  };

  static LessonPlayback parsePlayback(Map<String, dynamic> json) =>
      LessonPlayback(
        lessonId: _s(json['lessonId']),
        kind: _s(json['kind'], fallback: 'video'),
        mimeType: _s(json['mimeType']),
        sizeBytes: _i(json['sizeBytes']),
        durationSeconds: (json['durationSeconds'] as num?)?.toInt(),
        url: _s(json['url']),
        hlsUrl: json['hlsUrl'] as String?,
        urlExpiresAt: _dt(json['urlExpiresAt']),
        resumeAtSeconds: _i(json['resumeAtSeconds']),
      );

  static Map<String, dynamic> asMap(Object? raw) => raw is Map<Object?, Object?>
      ? raw.map((k, v) => MapEntry(k.toString(), v))
      : <String, dynamic>{};

  static List<Map<String, dynamic>> asMapList(Object? raw) => raw is List<Object?>
      ? raw.map(asMap).toList(growable: false)
      : const <Map<String, dynamic>>[];

  static String _s(Object? v, {String fallback = ''}) =>
      v?.toString() ?? fallback;
  static int _i(Object? v) => (v as num?)?.toInt() ?? 0;
  static DateTime _dt(Object? v) =>
      DateTime.tryParse(v?.toString() ?? '')?.toUtc() ??
      DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
}
