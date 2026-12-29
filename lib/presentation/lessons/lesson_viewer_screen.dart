import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/app_strings.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_motion.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../core/clock_provider.dart';
import '../../core/errors/result.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/progress.dart';
import '../courses/course_detail_screen.dart';
import '../shared/state_views.dart';
import '../shared/study_top_bar.dart';
import '../state/app_providers.dart';
import '../state/courses_notifier.dart';
import '../state/preferences_notifier.dart';
import 'lesson_audio_card.dart';
import 'lesson_video_player.dart';

/// Lesson viewer with StudyTopBar, audio/video playback, article reader,
/// optimistic completion toggle, lesson navigation, and timestamped notes.
class LessonViewerScreen extends ConsumerStatefulWidget {
  const LessonViewerScreen({
    super.key,
    required this.courseId,
    required this.lessonId,
    this.initialSeekSeconds,
  });

  final String courseId;
  final String lessonId;
  final int? initialSeekSeconds;

  @override
  ConsumerState<LessonViewerScreen> createState() => _LessonViewerScreenState();
}

class _LessonViewerScreenState extends ConsumerState<LessonViewerScreen> {
  final _noteCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _playerKey = GlobalKey<LessonVideoPlayerState>();
  final _positionSec = ValueNotifier<int>(0);
  bool _saving = false;
  bool _savingNote = false;
  bool _attachTimestamp = false;
  bool? _optimisticCompleted;
  bool _optimisticPending = false;
  LessonProgress? _localProgress;
  List<NoteEntity> _notes = const <NoteEntity>[];

  @override
  void initState() {
    super.initState();
    unawaited(_loadNotes());
  }

  @override
  void didUpdateWidget(covariant LessonViewerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lessonId != widget.lessonId) {
      _optimisticCompleted = null;
      _optimisticPending = false;
      _localProgress = null;
      _attachTimestamp = false;
      _positionSec.value = 0;
      _noteCtrl.clear();
      unawaited(_loadNotes());
    }
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    _scrollCtrl.dispose();
    _positionSec.dispose();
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

  Future<void> _markComplete(bool nextCompleted, int resumeSec) async {
    final messenger = ScaffoldMessenger.of(context);
    fireHaptic(context, ref, (h) => nextCompleted ? h.success : h.commit);
    final prevOpt = _optimisticCompleted;
    final prevPending = _optimisticPending;
    setState(() {
      _saving = true;
      _optimisticCompleted = nextCompleted;
      _optimisticPending = true;
    });
    final res = await ref
        .read(learningRepositoryProvider)
        .saveLessonProgress(
          lessonId: widget.lessonId,
          positionSeconds: resumeSec,
          completed: nextCompleted,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    switch (res) {
      case Ok<LessonProgress>(:final value):
        setState(() {
          _optimisticCompleted = null;
          _optimisticPending = false;
          _localProgress = value;
        });
        ref.invalidate(courseDetailProvider(widget.courseId));
        ref.invalidate(myCoursesProvider);
        messenger.clearSnackBars();
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              nextCompleted
                  ? 'Saved locally as complete — queued to sync.'
                  : 'Marked incomplete — saved locally.',
            ),
          ),
        );
      case Err<LessonProgress>(:final failure):
        setState(() {
          _optimisticCompleted = prevOpt;
          _optimisticPending = prevPending;
        });
        messenger.clearSnackBars();
        messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  Future<void> _addNote() async {
    final text = _noteCtrl.text.trim();
    if (text.isEmpty || _savingNote) return;
    final messenger = ScaffoldMessenger.of(context);
    fireHaptic(context, ref, (h) => h.commit);
    final sec = _attachTimestamp && _positionSec.value > 0
        ? _positionSec.value
        : null;
    setState(() => _savingNote = true);
    final res = await ref
        .read(learningRepositoryProvider)
        .saveNote(lessonId: widget.lessonId, body: text, atSeconds: sec);
    if (!mounted) return;
    setState(() => _savingNote = false);
    switch (res) {
      case Ok<NoteEntity>():
        _noteCtrl.clear();
        setState(() => _attachTimestamp = false);
        await _loadNotes();
      case Err<NoteEntity>(:final failure):
        messenger.clearSnackBars();
        messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  Future<void> _addVideoBookmark(int seconds) async {
    final messenger = ScaffoldMessenger.of(context);
    final stamp = formatMediaSeconds(seconds);
    final alreadyExists = _notes.any(
      (n) => n.isVideoBookmark && (n.atSeconds! - seconds).abs() <= 1,
    );
    if (alreadyExists) {
      fireHaptic(context, ref, (h) => h.select);
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(content: Text('Already bookmarked around $stamp')),
      );
      return;
    }
    fireHaptic(context, ref, (h) => h.commit);
    final res = await ref
        .read(learningRepositoryProvider)
        .saveNote(
          lessonId: widget.lessonId,
          body: 'Bookmark at $stamp',
          atSeconds: seconds,
        );
    if (!mounted) return;
    switch (res) {
      case Ok<NoteEntity>():
        await _loadNotes();
        if (!mounted) return;
        messenger.clearSnackBars();
        messenger.showSnackBar(
          SnackBar(content: Text('Bookmarked at $stamp')),
        );
      case Err<NoteEntity>(:final failure):
        messenger.clearSnackBars();
        messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  Future<void> _deleteNote(NoteEntity note) async {
    final messenger = ScaffoldMessenger.of(context);
    fireHaptic(context, ref, (h) => h.commit);
    final res = await ref.read(learningRepositoryProvider).deleteNote(note.id);
    if (!mounted) return;
    switch (res) {
      case Ok<void>():
        await _loadNotes();
        if (!mounted) return;
        messenger.clearSnackBars();
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              note.isVideoBookmark ? 'Removed bookmark' : 'Deleted note',
            ),
          ),
        );
      case Err<void>(:final failure):
        messenger.clearSnackBars();
        messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  void _jumpToSeconds(int seconds) {
    fireHaptic(context, ref, (h) => h.select);
    final motion = AppMotion.of(context);
    if (_scrollCtrl.hasClients && _scrollCtrl.offset > 0) {
      final dur = AppMotion.resolve(context, motion.normal);
      if (dur == Duration.zero) {
        _scrollCtrl.jumpTo(0);
      } else {
        unawaited(_scrollCtrl.animateTo(0, duration: dur, curve: motion.enterCurve));
      }
    }
    unawaited(_playerKey.currentState?.seekToSeconds(seconds));
  }

  void _navigateToLesson(LessonEntity target) {
    fireHaptic(context, ref, (h) => h.select);
    context.pushReplacement('/lesson/${widget.courseId}/${target.id}');
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final bundleAsync = ref.watch(courseDetailProvider(widget.courseId));
    final spacing = AppSpacing.of(context);

    return bundleAsync.when(
      loading: () => const Scaffold(
        appBar: StudyTopBar(title: 'Lesson'),
        body: StateSkeletonList(itemCount: 2),
      ),
      error: (err, _) => Scaffold(
        appBar: const StudyTopBar(title: 'Lesson'),
        body: StateErrorView(
          error: err,
          onRetry: () => ref.invalidate(courseDetailProvider(widget.courseId)),
        ),
      ),
      data: (bundle) {
        final idx = bundle.lessons.indexWhere((l) => l.id == widget.lessonId);
        if (idx < 0) {
          return const Scaffold(
            appBar: StudyTopBar(title: 'Lesson'),
            body: StateEmptyView(
              icon: Icons.article_outlined,
              title: 'Lesson not found locally',
              message: 'Reconnect briefly to download this lesson.',
            ),
          );
        }
        final lesson = bundle.lessons[idx];
        final totalLessons = bundle.lessons.length;
        final prevLesson = idx > 0 ? bundle.lessons[idx - 1] : null;
        final nextLesson =
            idx < totalLessons - 1 ? bundle.lessons[idx + 1] : null;
        final repoProgress = bundle.progress[lesson.id];
        final progress =
            (_localProgress != null &&
                _localProgress!.lessonId == lesson.id &&
                (repoProgress == null ||
                    _localProgress!.clientUpdatedAt.isAfter(
                      repoProgress.clientUpdatedAt,
                    )))
            ? _localProgress
            : repoProgress;
        final completed =
            _optimisticCompleted ?? (progress?.isCompleted ?? false);
        final hasMedia =
            lesson.type == 'video' ||
            lesson.type == 'audio' ||
            lesson.mediaId != null;
        final lessonRepo = ref.read(learningRepositoryProvider);
        final now = ref.read(clockProvider).now();
        final typeLabel = _lessonTypeLabel(lesson.type);

        final bookmarks = _notes
            .where((n) => n.isVideoBookmark)
            .toList(growable: false)
          ..sort((a, b) => (a.atSeconds ?? 0).compareTo(b.atSeconds ?? 0));
        final studyNotes = _notes
            .where((n) => !n.isVideoBookmark)
            .toList(growable: false);
        final resumeSec = widget.initialSeekSeconds ?? (progress?.positionSeconds ?? 0);

        return Scaffold(
          appBar: StudyTopBar(
            title: lesson.title,
            subtitle: 'Lesson ${idx + 1} of $totalLessons · $typeLabel',
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                controller: _scrollCtrl,
                padding: EdgeInsets.all(spacing.lg),
                children: <Widget>[
                  if (hasMedia) ...<Widget>[
                    LessonVideoPlayer(
                      key: _playerKey,
                      lessonId: lesson.id,
                      title: lesson.title,
                      category: bundle.course.category,
                      isAudio: lesson.type == 'audio',
                      initialResumeSeconds: resumeSec,
                      bookmarks: bookmarks,
                      onAddBookmark: (sec) => unawaited(_addVideoBookmark(sec)),
                      onDeleteBookmark: (note) => unawaited(_deleteNote(note)),
                      onPositionChanged: (sec) {
                        if (_positionSec.value != sec) {
                          _positionSec.value = sec;
                        }
                      },
                      onSavePosition: (sec) {
                        _positionSec.value = sec;
                        if (!bundle.course.isEnrolled) return;
                        unawaited(
                          lessonRepo
                              .saveLessonProgress(
                                lessonId: lesson.id,
                                positionSeconds: sec,
                                completed: completed,
                              )
                              .then((_) {
                                if (mounted) {
                                  ref.invalidate(myCoursesProvider);
                                  ref.invalidate(
                                    courseDetailProvider(widget.courseId),
                                  );
                                }
                              }),
                        );
                      },
                    ),
                    SizedBox(height: spacing.lg),
                  ],
                  if (lesson.content != null &&
                      lesson.content!.trim().isNotEmpty) ...<Widget>[
                    _ArticleReaderCard(content: lesson.content!),
                    SizedBox(height: spacing.lg),
                  ],
                  if (bundle.course.isEnrolled)
                    _CompleteLessonButton(
                      strings: s,
                      completed: completed,
                      saving: _saving,
                      onPressed: () {
                        final resumeSec = _positionSec.value > 0
                            ? _positionSec.value
                            : (progress?.positionSeconds ?? 0);
                        unawaited(_markComplete(!completed, resumeSec));
                      },
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: () =>
                          context.push('/course/${widget.courseId}'),
                      icon: const ExcludeSemantics(
                        child: Icon(Icons.lock_open_rounded),
                      ),
                      label: Text(s.enrollToTrack),
                    ),
                  SizedBox(height: spacing.md),
                  _LessonNavBar(
                    strings: s,
                    prevLesson: prevLesson,
                    nextLesson: nextLesson,
                    onNavigate: _navigateToLesson,
                  ),
                  SizedBox(height: spacing.xl),
                  _StudyNotesSection(
                    noteCtrl: _noteCtrl,
                    positionSec: _positionSec,
                    attachTimestamp: _attachTimestamp,
                    savingNote: _savingNote,
                    notes: studyNotes,
                    now: now,
                    onToggleAttach: (v) =>
                        setState(() => _attachTimestamp = v),
                    onSaveNote: () => unawaited(_addNote()),
                    onJumpSeconds: hasMedia ? _jumpToSeconds : null,
                    onDeleteNote: (note) => unawaited(_deleteNote(note)),
                  ),
                  SizedBox(height: spacing.xl),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

String _lessonTypeLabel(String raw) => switch (raw.toLowerCase()) {
  'audio' => 'Audio',
  'video' => 'Video',
  'article' || 'text' => 'Article',
  _ => raw.isEmpty ? 'Lesson' : '${raw[0].toUpperCase()}${raw.substring(1)}',
};

String _formatNoteTime(DateTime createdAt, DateTime now) {
  final diff = now.difference(createdAt);
  if (diff.inSeconds < 60) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  const months = <String>[
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${createdAt.day} ${months[createdAt.month - 1]}';
}

class _ArticleReaderCard extends StatelessWidget {
  const _ArticleReaderCard({required this.content});

  final String content;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: EdgeInsets.all(spacing.xl),
      decoration: ShapeDecoration(
        color: colors.surface,
        shape: shapes.cardShape(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              ExcludeSemantics(
                child: Icon(
                  Icons.menu_book_outlined,
                  size: 18,
                  color: colors.primary,
                ),
              ),
              SizedBox(width: spacing.sm),
              Text(
                'Lesson reading',
                style: textTheme.labelLarge?.copyWith(color: colors.primary),
              ),
            ],
          ),
          SizedBox(height: spacing.md),
          SelectableText(
            content,
            style: textTheme.bodyLarge?.copyWith(
              height: 1.65,
              color: colors.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompleteLessonButton extends StatelessWidget {
  const _CompleteLessonButton({
    required this.strings,
    required this.completed,
    required this.saving,
    required this.onPressed,
  });

  final AppStrings strings;
  final bool completed;
  final bool saving;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);

    return Semantics(
      button: true,
      label: completed
          ? 'Lesson completed. Double tap to mark incomplete.'
          : 'Mark lesson complete',
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: saving ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor:
                completed ? colors.statusSyncedSoft : colors.primary,
            foregroundColor: completed ? colors.statusSynced : colors.onPrimary,
            side: completed
                ? BorderSide(color: colors.statusSynced)
                : BorderSide.none,
            minimumSize: Size(spacing.touchTarget, 52),
            shape: shapes.controlShape(),
          ),
          icon: ExcludeSemantics(
            child: Icon(
              completed
                  ? Icons.check_circle_rounded
                  : Icons.check_circle_outline_rounded,
            ),
          ),
          label: Text(
            completed ? strings.completedUndo : strings.markComplete,
          ),
        ),
      ),
    );
  }
}

class _LessonNavBar extends StatelessWidget {
  const _LessonNavBar({
    required this.strings,
    required this.prevLesson,
    required this.nextLesson,
    required this.onNavigate,
  });

  final AppStrings strings;
  final LessonEntity? prevLesson;
  final LessonEntity? nextLesson;
  final ValueChanged<LessonEntity> onNavigate;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;
    final prevLocked = prevLesson?.isLocked ?? false;
    final nextLocked = nextLesson?.isLocked ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          spacing: spacing.sm,
          runSpacing: spacing.sm,
          alignment: WrapAlignment.spaceBetween,
          children: <Widget>[
            OutlinedButton.icon(
              onPressed: (prevLesson != null && !prevLocked)
                  ? () => onNavigate(prevLesson!)
                  : null,
              icon: const ExcludeSemantics(
                child: Icon(Icons.arrow_back_rounded, size: 18),
              ),
              label: Text(strings.previous),
            ),
            OutlinedButton.icon(
              onPressed: (nextLesson != null && !nextLocked)
                  ? () => onNavigate(nextLesson!)
                  : null,
              iconAlignment: IconAlignment.end,
              icon: ExcludeSemantics(
                child: Icon(
                  nextLocked
                      ? Icons.lock_outline_rounded
                      : Icons.arrow_forward_rounded,
                  size: 18,
                ),
              ),
              label: Text(nextLocked ? strings.nextLocked : strings.nextLesson),
            ),
          ],
        ),
        if (nextLocked || prevLocked) ...<Widget>[
          SizedBox(height: spacing.sm),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: spacing.md,
              vertical: spacing.sm,
            ),
            decoration: ShapeDecoration(
              color: colors.statusPendingSoft,
              shape: shapes.controlShape(
                side: BorderSide(color: colors.statusPending),
              ),
            ),
            child: Row(
              children: <Widget>[
                ExcludeSemantics(
                  child: Icon(
                    Icons.lock_outline_rounded,
                    size: 16,
                    color: colors.statusPending,
                  ),
                ),
                SizedBox(width: spacing.sm),
                Expanded(
                  child: Text(
                    'Enroll to unlock the remaining lessons in this course.',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.statusPending,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _StudyNotesSection extends StatelessWidget {
  const _StudyNotesSection({
    required this.noteCtrl,
    required this.positionSec,
    required this.attachTimestamp,
    required this.savingNote,
    required this.notes,
    required this.now,
    required this.onToggleAttach,
    required this.onSaveNote,
    this.onJumpSeconds,
    this.onDeleteNote,
  });

  final TextEditingController noteCtrl;
  final ValueNotifier<int> positionSec;
  final bool attachTimestamp;
  final bool savingNote;
  final List<NoteEntity> notes;
  final DateTime now;
  final ValueChanged<bool> onToggleAttach;
  final VoidCallback onSaveNote;
  final ValueChanged<int>? onJumpSeconds;
  final ValueChanged<NoteEntity>? onDeleteNote;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: spacing.sm,
          runSpacing: spacing.xs,
          children: <Widget>[
            Text(
              'Study notes (${notes.length})',
              style: textTheme.titleLarge,
            ),
            Text(
              'Saved offline',
              style: textTheme.labelMedium?.copyWith(
                color: colors.inkSecondary,
              ),
            ),
          ],
        ),
        SizedBox(height: spacing.md),
        Container(
          padding: EdgeInsets.all(spacing.md),
          decoration: ShapeDecoration(
            color: colors.surface,
            shape: shapes.cardShape(),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextField(
                controller: noteCtrl,
                minLines: 2,
                maxLines: 5,
                textInputAction: TextInputAction.newline,
                decoration: const InputDecoration(
                  hintText: 'Write a study note or key takeaway…',
                ),
              ),
              SizedBox(height: spacing.sm),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: spacing.sm,
                runSpacing: spacing.sm,
                children: <Widget>[
                  ValueListenableBuilder<int>(
                    valueListenable: positionSec,
                    builder: (_, sec, _) {
                      if (sec <= 0) return const SizedBox.shrink();
                      final stamp = formatMediaSeconds(sec);
                      return FilterChip(
                        selected: attachTimestamp,
                        onSelected: onToggleAttach,
                        avatar: const ExcludeSemantics(
                          child: Icon(Icons.schedule_rounded, size: 16),
                        ),
                        label: Text(
                          'Attach $stamp',
                          style: textTheme.labelMedium?.copyWith(
                            fontFeatures: AppTypography.tabularFigures,
                          ),
                        ),
                      );
                    },
                  ),
                  ElevatedButton.icon(
                    onPressed: savingNote ? null : onSaveNote,
                    icon: const ExcludeSemantics(
                      child: Icon(Icons.bookmark_add_outlined, size: 18),
                    ),
                    label: Text(savingNote ? 'Saving…' : 'Save note'),
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(height: spacing.md),
        if (notes.isEmpty)
          Container(
            padding: EdgeInsets.all(spacing.lg),
            decoration: ShapeDecoration(
              color: colors.surfaceMuted,
              shape: shapes.controlShape(),
            ),
            child: Text(
              'No notes yet. Jot down an idea or attach a timestamp while studying.',
              style: textTheme.bodyMedium?.copyWith(color: colors.inkSecondary),
              textAlign: TextAlign.center,
            ),
          )
        else
          for (final note in notes) ...<Widget>[
            _NoteCard(
              note: note,
              now: now,
              onJumpSeconds: onJumpSeconds,
              onDelete: onDeleteNote == null ? null : () => onDeleteNote!(note),
            ),
            SizedBox(height: spacing.sm),
          ],
      ],
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.note,
    required this.now,
    this.onJumpSeconds,
    this.onDelete,
  });

  final NoteEntity note;
  final DateTime now;
  final ValueChanged<int>? onJumpSeconds;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;
    final hasStamp = note.atSeconds != null && note.atSeconds! >= 0;

    return ClipRRect(
      borderRadius: shapes.controlRadius,
      child: Container(
        color: colors.surface,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ColoredBox(
                color: hasStamp ? colors.accent : colors.primary,
                child: const SizedBox(width: 4),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.all(spacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Wrap(
                              spacing: spacing.sm,
                              runSpacing: spacing.xs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                if (hasStamp)
                                  Semantics(
                                    button: onJumpSeconds != null,
                                    label:
                                        'Jump video to ${formatMediaSeconds(note.atSeconds!)}',
                                    child: Material(
                                      color: colors.accentSoft,
                                      shape: shapes.pillShape(),
                                      child: InkWell(
                                        onTap: onJumpSeconds == null
                                            ? null
                                            : () => onJumpSeconds!(
                                                note.atSeconds!,
                                              ),
                                        customBorder: shapes.pillShape(),
                                        child: Padding(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: spacing.sm + 2,
                                            vertical: spacing.xs,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: <Widget>[
                                              ExcludeSemantics(
                                                child: Icon(
                                                  Icons.play_arrow_rounded,
                                                  size: 14,
                                                  color: colors.accent,
                                                ),
                                              ),
                                              SizedBox(width: spacing.xs / 2),
                                              Text(
                                                formatMediaSeconds(
                                                  note.atSeconds!,
                                                ),
                                                style: textTheme.labelSmall
                                                    ?.copyWith(
                                                      color: colors.accent,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontFeatures:
                                                          AppTypography
                                                              .tabularFigures,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                Text(
                                  _formatNoteTime(note.createdAt, now),
                                  style: textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                          if (onDelete != null)
                            IconButton(
                              tooltip: 'Delete note',
                              visualDensity: VisualDensity.compact,
                              onPressed: onDelete,
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: colors.inkSecondary,
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: spacing.xs),
                      Text(
                        note.body,
                        style: textTheme.bodyMedium?.copyWith(height: 1.55),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
