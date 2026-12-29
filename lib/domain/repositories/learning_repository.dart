import '../../core/errors/result.dart';
import '../entities/course.dart';
import '../entities/playback.dart';
import '../entities/progress.dart';

/// Single source of truth for courses, lessons, local-first progress, and bookmarks.
abstract interface class LearningRepository {
  Future<Result<List<EnrolledCourseItem>>> loadMyCourses({bool refresh = false});

  Future<Result<List<CourseEntity>>> loadCatalog({
    String query = '',
    bool refresh = false,
  });

  Future<Result<CourseEntity>> loadCourseDetail(
    String courseId, {
    bool refresh = false,
  });

  Future<Result<List<LessonEntity>>> loadCourseLessons(
    String courseId, {
    bool refresh = false,
  });

  Future<Result<Map<String, LessonProgress>>> loadCourseProgressMap(
    String courseId,
  );

  Future<Result<LessonProgress>> saveLessonProgress({
    required String lessonId,
    required int positionSeconds,
    required bool completed,
  });

  Future<Result<bool>> toggleBookmark(String courseId);

  Future<Result<void>> enrollInCourse(String courseId);

  Future<Result<List<NoteEntity>>> loadLessonNotes(String lessonId);

  Future<Result<NoteEntity>> saveNote({
    required String lessonId,
    required String body,
    int? atSeconds,
  });

  Future<Result<void>> deleteNote(String noteId);

  Future<Result<LessonPlayback>> loadLessonPlayback(String lessonId);
}
