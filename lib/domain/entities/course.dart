/// Pure Dart course entity mirroring the LMS API `Course` schema.
/// Note: `isBookmarked` and `lessonCount` from sync are snapshots; derive live
/// UI counts and bookmark state from local rows when available.
final class CourseEntity {
  const CourseEntity({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.level,
    required this.status,
    required this.instructorId,
    required this.instructorName,
    required this.lessonCount,
    required this.studentCount,
    required this.isEnrolled,
    required this.isBookmarked,
    required this.price,
    required this.ratingCount,
    required this.rev,
    required this.createdAt,
    required this.updatedAt,
    this.thumbnailUrl,
    this.ratingAverage,
  });

  final String id;
  final String title;
  final String description;
  final String category;
  final String level;
  final String status;
  final String? thumbnailUrl;
  final String instructorId;
  final String instructorName;
  final int lessonCount;
  final int studentCount;
  final bool isEnrolled;
  final bool isBookmarked;
  final int price;
  final double? ratingAverage;
  final int ratingCount;
  final int rev;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isFree => price <= 0;

  CourseEntity copyWith({
    bool? isEnrolled,
    bool? isBookmarked,
    int? lessonCount,
  }) => CourseEntity(
    id: id,
    title: title,
    description: description,
    category: category,
    level: level,
    status: status,
    thumbnailUrl: thumbnailUrl,
    instructorId: instructorId,
    instructorName: instructorName,
    lessonCount: lessonCount ?? this.lessonCount,
    studentCount: studentCount,
    isEnrolled: isEnrolled ?? this.isEnrolled,
    isBookmarked: isBookmarked ?? this.isBookmarked,
    price: price,
    ratingAverage: ratingAverage,
    ratingCount: ratingCount,
    rev: rev,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );
}

/// Pure Dart lesson entity mirroring the LMS API `Lesson` schema.
final class LessonEntity {
  const LessonEntity({
    required this.id,
    required this.courseId,
    required this.title,
    required this.type,
    required this.position,
    required this.isPreview,
    required this.isLocked,
    required this.rev,
    required this.createdAt,
    required this.updatedAt,
    this.content,
    this.mediaId,
    this.durationSeconds,
  });

  final String id;
  final String courseId;
  final String title;
  final String type;
  final String? content;
  final String? mediaId;
  final int? durationSeconds;
  final int position;
  final bool isPreview;
  final bool isLocked;
  final int rev;
  final DateTime createdAt;
  final DateTime updatedAt;
}

/// Enrolled course paired with locally computed completion percentage.
final class EnrolledCourseItem {
  const EnrolledCourseItem({
    required this.course,
    required this.completedLessons,
    required this.totalLessons,
    required this.hasPendingSync,
    this.lastLessonId,
    this.lastLessonTitle,
    this.lastPositionSeconds = 0,
  });

  final CourseEntity course;
  final int completedLessons;
  final int totalLessons;
  final bool hasPendingSync;
  final String? lastLessonId;
  final String? lastLessonTitle;
  final int lastPositionSeconds;

  int get percent {
    final denom = totalLessons > 0 ? totalLessons : course.lessonCount;
    if (denom <= 0) return 0;
    final raw = ((completedLessons / denom) * 100).round();
    return raw.clamp(0, 100);
  }

  bool get isCompleted => percent >= 100;
}
