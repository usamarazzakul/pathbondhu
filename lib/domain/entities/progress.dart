/// Canonical sync status used for redundant icon + label + color encoding.
enum SyncBadgeState {
  synced,
  pending,
  offline,
  error,
}

/// Pure Dart lesson progress entity mirroring the LMS API `Progress` schema.
final class LessonProgress {
  const LessonProgress({
    required this.id,
    required this.lessonId,
    required this.positionSeconds,
    required this.status,
    required this.rev,
    required this.clientUpdatedAt,
    required this.updatedAt,
    this.isPendingSync = false,
  });

  final String id;
  final String lessonId;
  final int positionSeconds;
  final String status;
  final int rev;
  final DateTime clientUpdatedAt;
  final DateTime updatedAt;
  final bool isPendingSync;

  bool get isCompleted => status == 'completed';

  LessonProgress copyWith({
    int? positionSeconds,
    String? status,
    DateTime? clientUpdatedAt,
    DateTime? updatedAt,
    bool? isPendingSync,
  }) => LessonProgress(
    id: id,
    lessonId: lessonId,
    positionSeconds: positionSeconds ?? this.positionSeconds,
    status: status ?? this.status,
    rev: rev,
    clientUpdatedAt: clientUpdatedAt ?? this.clientUpdatedAt,
    updatedAt: updatedAt ?? this.updatedAt,
    isPendingSync: isPendingSync ?? this.isPendingSync,
  );
}

/// Pure Dart note entity mirroring the LMS API `Note` schema.
final class NoteEntity {
  const NoteEntity({
    required this.id,
    required this.lessonId,
    required this.body,
    required this.rev,
    required this.createdAt,
    required this.updatedAt,
    this.atSeconds,
    this.isPendingSync = false,
  });

  final String id;
  final String lessonId;
  final String body;
  final int? atSeconds;
  final int rev;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isPendingSync;

  /// True for 1-tap video timestamp bookmarks, kept separate from written study notes.
  bool get isVideoBookmark =>
      atSeconds != null && body.trim().startsWith('Bookmark at ');
}

/// Snapshot shown inside Profile Sync Diagnostics sheet.
final class SyncDiagnostics {
  const SyncDiagnostics({
    required this.isOnline,
    required this.wsConnected,
    required this.pendingCount,
    required this.cachedEntityCount,
    required this.cursor,
    this.lastSyncedAt,
    this.lastError,
  });

  final bool isOnline;
  final bool wsConnected;
  final int pendingCount;
  final int cachedEntityCount;
  final String? cursor;
  final DateTime? lastSyncedAt;
  final String? lastError;

  SyncBadgeState get badgeState {
    if (lastError != null && lastError!.isNotEmpty) return SyncBadgeState.error;
    if (!isOnline) return SyncBadgeState.offline;
    if (pendingCount > 0) return SyncBadgeState.pending;
    return SyncBadgeState.synced;
  }
}

/// Summary returned after pushing outbox mutations and pulling deltas.
final class SyncRunResult {
  const SyncRunResult({
    required this.pushedCount,
    required this.pulledChanges,
    required this.remainingPending,
    required this.resetCursor,
  });

  final int pushedCount;
  final int pulledChanges;
  final int remainingPending;
  final bool resetCursor;
}
