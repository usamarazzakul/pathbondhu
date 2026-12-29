import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/errors/result.dart';
import '../../domain/entities/progress.dart';
import '../courses/course_detail_screen.dart';
import '../shared/state_views.dart';
import '../shared/sync_status_chip.dart';
import '../state/app_providers.dart';
import '../state/courses_notifier.dart';
import 'lesson_video_player.dart';

/// Lesson viewer with local-first Mark Complete + offline Notes queued to outbox.
class LessonViewerScreen extends ConsumerStatefulWidget {
  const LessonViewerScreen({
    super.key,
    required this.courseId,
    required this.lessonId,
  });

  final String courseId;
  final String lessonId;

  @override
  ConsumerState<LessonViewerScreen> createState() => _LessonViewerScreenState();
}

class _LessonViewerScreenState extends ConsumerState<LessonViewerScreen> {
  final _noteCtrl = TextEditingController();
  bool _saving = false;
  int _latestPositionSec = 0;
  List<NoteEntity> _notes = const <NoteEntity>[];

  @override
  void initState() {
    super.initState();
    unawaited(_loadNotes());
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadNotes() async {
    final res = await ref
        .read(learningRepositoryProvider)
        .loadLessonNotes(widget.lessonId);
    if (!mounted) return;
    if (res case Ok<List<NoteEntity>>(:final value)) {
      setState(() => _notes = value);
    }
  }

  Future<void> _markComplete(bool completed, int resumeSec) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    final res = await ref.read(learningRepositoryProvider).saveLessonProgress(
      lessonId: widget.lessonId,
      positionSeconds: resumeSec,
      completed: completed,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (res case Ok<LessonProgress>()) {
      ref.invalidate(courseDetailProvider(widget.courseId));
      ref.invalidate(myCoursesProvider);
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            completed
                ? 'Saved locally as complete — queued to sync.'
                : 'Progress saved locally.',
          ),
        ),
      );
    }
  }

  Future<void> _addNote() async {
    final text = _noteCtrl.text.trim();
    if (text.isEmpty) return;
    final res = await ref
        .read(learningRepositoryProvider)
        .saveNote(lessonId: widget.lessonId, body: text);
    if (!mounted) return;
    if (res case Ok<NoteEntity>()) {
      _noteCtrl.clear();
      await _loadNotes();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bundleAsync = ref.watch(courseDetailProvider(widget.courseId));
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Lesson')),
      body: bundleAsync.when(
        loading: () => const StateSkeletonList(itemCount: 2),
        error: (err, _) => StateErrorView(
          error: err,
          onRetry: () => ref.invalidate(courseDetailProvider(widget.courseId)),
        ),
        data: (bundle) {
          final lesson = bundle.lessons.where((l) => l.id == widget.lessonId).firstOrNull;
          if (lesson == null) {
            return const StateEmptyView(
              icon: Icons.article_outlined,
              title: 'Lesson not found locally',
              message: 'Reconnect briefly to download this lesson.',
            );
          }
          final lessonRepo = ref.read(learningRepositoryProvider);
          final progress = bundle.progress[lesson.id];
          final completed = progress?.isCompleted ?? false;
          final badge = (progress?.isPendingSync ?? false)
              ? SyncBadgeState.pending
              : SyncBadgeState.synced;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: EdgeInsets.all(spacing.lg),
                children: <Widget>[
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: spacing.sm,
                    runSpacing: spacing.sm,
                    children: <Widget>[
                      Text(lesson.type.toUpperCase(), style: textTheme.labelSmall),
                      SyncStatusChip(state: badge),
                    ],
                  ),
                  SizedBox(height: spacing.sm),
                  Text(lesson.title, style: textTheme.headlineMedium),
                  SizedBox(height: spacing.lg),
                  if (lesson.type == 'video' ||
                      lesson.type == 'audio' ||
                      lesson.mediaId != null) ...<Widget>[
                    LessonVideoPlayer(
                      lessonId: lesson.id,
                      initialResumeSeconds: progress?.positionSeconds ?? 0,
                      onSavePosition: (sec) {
                        _latestPositionSec = sec;
                        unawaited(
                          lessonRepo.saveLessonProgress(
                            lessonId: lesson.id,
                            positionSeconds: sec,
                            completed: completed,
                          ),
                        );
                      },
                    ),
                    SizedBox(height: spacing.md),
                  ],
                  if (lesson.content != null &&
                      lesson.content!.trim().isNotEmpty) ...<Widget>[
                    Container(
                      padding: EdgeInsets.all(spacing.lg),
                      decoration: ShapeDecoration(
                        color: colors.surface,
                        shape: shapes.cardShape(
                          side: BorderSide(color: colors.border),
                        ),
                      ),
                      child: Text(lesson.content!, style: textTheme.bodyLarge),
                    ),
                    SizedBox(height: spacing.lg),
                  ],
                  ElevatedButton.icon(
                    onPressed: _saving
                        ? null
                        : () => _markComplete(
                            !completed,
                            _latestPositionSec > 0
                                ? _latestPositionSec
                                : (progress?.positionSeconds ?? 0),
                          ),
                    icon: Icon(
                      completed ? Icons.check_circle_rounded : Icons.check_rounded,
                    ),
                    label: Text(
                      completed ? 'Completed (tap to undo)' : 'Mark complete',
                    ),
                  ),
                  SizedBox(height: spacing.xl),
                  Text('Study notes (saved offline)', style: textTheme.titleLarge),
                  SizedBox(height: spacing.sm),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          controller: _noteCtrl,
                          decoration: const InputDecoration(hintText: 'Write a quick note…'),
                        ),
                      ),
                      SizedBox(width: spacing.sm),
                      IconButton.filled(
                        tooltip: 'Save note',
                        onPressed: _addNote,
                        icon: const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                  SizedBox(height: spacing.md),
                  for (final n in _notes) ...<Widget>[
                    Container(
                      padding: EdgeInsets.all(spacing.md),
                      decoration: ShapeDecoration(
                        color: colors.surface,
                        shape: shapes.controlShape(side: BorderSide(color: colors.border)),
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(child: Text(n.body, style: textTheme.bodyMedium)),
                          if (n.isPendingSync)
                            const SyncStatusChip(state: SyncBadgeState.pending),
                        ],
                      ),
                    ),
                    SizedBox(height: spacing.sm),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
