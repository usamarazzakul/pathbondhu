/// Wire string constants for enums whose Swagger `oneOf`/`Enum` values were
/// collapsed when pasted. Keep all literals isolated here for easy adjustment.
abstract final class SyncEnums {
  // SyncPullResult.changes[].entity (6 entities)
  static const String entityCourse = 'course';
  static const String entityLesson = 'lesson';
  static const String entityEnrollment = 'enrollment';
  static const String entityProgress = 'progress';
  static const String entityNote = 'note';
  static const String entityBookmark = 'bookmark';

  // SyncPullResult.changes[].op (2 ops)
  static const String opUpsert = 'upsert';
  static const String opDelete = 'delete';

  // SyncMutation.type values (7 mutation kinds)
  static const String mutNoteUpsert = 'note.upsert';
  static const String mutNoteDelete = 'note.delete';
  static const String mutProgressUpsert = 'progress.upsert';
  static const String mutEnrollCreate = 'enrollment.create';
  static const String mutEnrollDelete = 'enrollment.delete';
  static const String mutBookmarkCreate = 'bookmark.create';
  static const String mutBookmarkDelete = 'bookmark.delete';

  // SyncPushResult.results[].status (3 outcomes)
  static const String pushApplied = 'applied';
  static const String pushConflict = 'conflict';
  static const String pushError = 'error';

  // Progress.status (2 values)
  static const String progressInProgress = 'in_progress';
  static const String progressCompleted = 'completed';
}
