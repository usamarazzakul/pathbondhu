import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_motion.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../core/errors/result.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/progress.dart';
import '../shared/progress_ring.dart';
import '../shared/state_views.dart';
import '../shared/study_top_bar.dart';
import '../shared/sync_status_chip.dart';
import '../state/app_providers.dart';
import '../state/courses_notifier.dart';
import '../state/preferences_notifier.dart';

typedef CourseDetailBundle = ({
  CourseEntity course,
  List<LessonEntity> lessons,
  Map<String, LessonProgress> progress,
});

final courseDetailProvider = FutureProvider.autoDispose
    .family<CourseDetailBundle, String>((ref, courseId) async {
      final repo = ref.read(learningRepositoryProvider);
      final courseRes = await repo.loadCourseDetail(courseId, refresh: true);
      final course = switch (courseRes) {
        Ok<CourseEntity>(:final value) => value,
        Err<CourseEntity>(:final failure) => throw failure,
      };
      final lessonsRes = await repo.loadCourseLessons(courseId, refresh: true);
      final lessons = switch (lessonsRes) {
        Ok<List<LessonEntity>>(:final value) => value,
        Err<List<LessonEntity>>() => const <LessonEntity>[],
      };
      final progRes = await repo.loadCourseProgressMap(courseId);
      final progress = switch (progRes) {
        Ok<Map<String, LessonProgress>>(:final value) => value,
        Err<Map<String, LessonProgress>>() => const <String, LessonProgress>{},
      };
      return (course: course, lessons: lessons, progress: progress);
    });

/// Editorial course overview with hero summary, actions, and vertical syllabus.
class CourseDetailScreen extends ConsumerStatefulWidget {
  const CourseDetailScreen({super.key, required this.courseId});

  final String courseId;

  @override
  ConsumerState<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends ConsumerState<CourseDetailScreen> {
  bool _enrolling = false;
  bool _togglingBookmark = false;

  Future<void> _enroll() async {
    if (_enrolling) return;
    setState(() => _enrolling = true);
    final messenger = ScaffoldMessenger.of(context);
    final res = await ref
        .read(learningRepositoryProvider)
        .enrollInCourse(widget.courseId);
    if (!mounted) return;
    setState(() => _enrolling = false);
    switch (res) {
      case Ok<void>():
        fireHaptic(context, ref, (h) => h.success);
        ref.invalidate(courseDetailProvider(widget.courseId));
        ref.invalidate(myCoursesProvider);
        ref.invalidate(catalogProvider);
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(const SnackBar(content: Text('Enrolled!')));
      case Err<void>(:final failure):
        fireHaptic(context, ref, (h) => h.reject);
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  Future<void> _toggleBookmark() async {
    if (_togglingBookmark) return;
    setState(() => _togglingBookmark = true);
    final messenger = ScaffoldMessenger.of(context);
    final res = await ref
        .read(learningRepositoryProvider)
        .toggleBookmark(widget.courseId);
    if (!mounted) return;
    setState(() => _togglingBookmark = false);
    switch (res) {
      case Ok<bool>(:final value):
        fireHaptic(context, ref, (h) => h.commit);
        ref.invalidate(courseDetailProvider(widget.courseId));
        ref.invalidate(catalogProvider);
        ref.invalidate(myCoursesProvider);
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              value
                  ? 'Saved to bookmarks'
                  : 'Removed from bookmarks',
            ),
          ),
        );
      case Err<bool>(:final failure):
        fireHaptic(context, ref, (h) => h.reject);
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  void _onLockedLessonTap() {
    fireHaptic(context, ref, (h) => h.reject);
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Enroll in this course to unlock this lesson.'),
      ),
    );
  }

  void _openLesson(String lessonId) {
    fireHaptic(context, ref, (h) => h.select);
    unawaited(context.push('/lesson/${widget.courseId}/$lessonId'));
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(courseDetailProvider(widget.courseId));
    final spacing = AppSpacing.of(context);
    final bundle = detailAsync.value;

    return Scaffold(
      appBar: StudyTopBar(
        title: 'Course overview',
        subtitle: bundle?.course.category,
        actions: <Widget>[
          if (bundle != null)
            StudyCircleIconButton(
              icon: bundle.course.isBookmarked
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_outline_rounded,
              tooltip: bundle.course.isBookmarked
                  ? 'Remove bookmark'
                  : 'Save course',
              onPressed: () => unawaited(_toggleBookmark()),
            ),
        ],
      ),
      body: detailAsync.when(
        skipLoadingOnRefresh: true,
        loading: () => const StateSkeletonList(),
        error: (err, _) => StateErrorView(
          error: err,
          onRetry: () => ref.invalidate(courseDetailProvider(widget.courseId)),
        ),
        data: (data) {
          final summary = _computeLessonSummary(data);
          return RefreshIndicator(
            onRefresh: () async =>
                ref.invalidate(courseDetailProvider(widget.courseId)),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    spacing.lg,
                    spacing.md,
                    spacing.lg,
                    spacing.xxl,
                  ),
                  children: <Widget>[
                    _CourseHeroCard(
                      course: data.course,
                      completedCount: summary.completedCount,
                      totalCount: summary.totalCount,
                    ),
                    if (data.course.description.trim().isNotEmpty) ...<Widget>[
                      SizedBox(height: spacing.lg),
                      _ExpandableDescription(
                        description: data.course.description.trim(),
                        onToggleHaptic: () =>
                            fireHaptic(context, ref, (h) => h.select),
                      ),
                    ],
                    SizedBox(height: spacing.lg),
                    _CourseActionBar(
                      course: data.course,
                      enrolling: _enrolling,
                      togglingBookmark: _togglingBookmark,
                      hasAnyCompleted: summary.completedCount > 0,
                      hasUnfinishedUnlocked: summary.nextLesson != null,
                      resumeLessonId: summary.ctaLesson?.id,
                      onEnroll: () => unawaited(_enroll()),
                      onOpenLesson: (id) {
                        fireHaptic(context, ref, (h) => h.commit);
                        unawaited(context.push('/lesson/${widget.courseId}/$id'));
                      },
                      onToggleBookmark: () => unawaited(_toggleBookmark()),
                      onOpenChat: () {
                        fireHaptic(context, ref, (h) => h.select);
                        unawaited(
                          context.push('/course/${widget.courseId}/chat'),
                        );
                      },
                      onOpenReviews: () {
                        fireHaptic(context, ref, (h) => h.select);
                        unawaited(
                          context.push('/course/${widget.courseId}/reviews'),
                        );
                      },
                    ),
                    SizedBox(height: spacing.xl),
                    _SyllabusSection(
                      course: data.course,
                      lessons: data.lessons,
                      progress: data.progress,
                      nextLessonId: summary.nextLesson?.id,
                      onOpenLesson: _openLesson,
                      onLockedTap: _onLockedLessonTap,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

typedef _LessonSummary = ({
  int completedCount,
  int totalCount,
  LessonEntity? nextLesson,
  LessonEntity? ctaLesson,
});

_LessonSummary _computeLessonSummary(CourseDetailBundle bundle) {
  var completed = 0;
  LessonEntity? firstUnfinishedUnlocked;
  LessonEntity? firstUnlocked;
  for (final lesson in bundle.lessons) {
    final done = bundle.progress[lesson.id]?.isCompleted ?? false;
    if (done) completed++;
    if (!lesson.isLocked) {
      firstUnlocked ??= lesson;
      if (!done) firstUnfinishedUnlocked ??= lesson;
    }
  }
  final total = bundle.lessons.isNotEmpty
      ? bundle.lessons.length
      : bundle.course.lessonCount;
  return (
    completedCount: completed,
    totalCount: total,
    nextLesson: firstUnfinishedUnlocked,
    ctaLesson: firstUnfinishedUnlocked ?? firstUnlocked,
  );
}

class _CourseHeroCard extends StatelessWidget {
  const _CourseHeroCard({
    required this.course,
    required this.completedCount,
    required this.totalCount,
  });

  final CourseEntity course;
  final int completedCount;
  final int totalCount;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;
    final wash = colors.washForCategory(course.category);
    final percent = totalCount > 0
        ? ((completedCount / totalCount) * 100).round().clamp(0, 100)
        : 0;
    final instructor = course.instructorName.trim().isEmpty
        ? 'Instructor'
        : course.instructorName.trim();

    return Container(
      padding: EdgeInsets.all(spacing.lg),
      decoration: ShapeDecoration(
        color: wash,
        shape: shapes.heroShape(side: BorderSide(color: colors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: spacing.sm,
            runSpacing: spacing.xs,
            children: <Widget>[
              _HeroPill(
                label: course.category,
                foreground: colors.inkPrimary,
                background: colors.surface,
                borderColor: colors.border,
              ),
              _HeroPill(
                label: course.level,
                foreground: colors.inkSecondary,
                background: colors.surface,
                borderColor: colors.border,
              ),
            ],
          ),
          SizedBox(height: spacing.md),
          Text(course.title, style: textTheme.headlineMedium),
          SizedBox(height: spacing.sm),
          Row(
            children: <Widget>[
              ExcludeSemantics(
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: ShapeDecoration(
                    color: colors.surface,
                    shape: shapes.pillShape(
                      side: BorderSide(color: colors.border),
                    ),
                  ),
                  child: Icon(
                    Icons.person_outline_rounded,
                    size: 16,
                    color: colors.inkSecondary,
                  ),
                ),
              ),
              SizedBox(width: spacing.sm),
              Expanded(
                child: Text(
                  instructor,
                  style: textTheme.titleSmall?.copyWith(
                    color: colors.inkPrimary,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: spacing.md),
          Wrap(
            spacing: spacing.sm,
            runSpacing: spacing.sm,
            children: <Widget>[
              _MetaChip(
                icon: Icons.menu_book_outlined,
                label: totalCount == 1 ? '1 lesson' : '$totalCount lessons',
              ),
              if (course.ratingAverage != null)
                _MetaChip(
                  icon: Icons.star_rounded,
                  iconColor: colors.accent,
                  label: course.ratingCount > 0
                      ? '${course.ratingAverage!.toStringAsFixed(1)} (${course.ratingCount})'
                      : course.ratingAverage!.toStringAsFixed(1),
                ),
              _MetaChip(
                icon: Icons.sell_outlined,
                iconColor: colors.primary,
                label: course.isFree ? 'Free' : '${course.price} BDT',
              ),
              _MetaChip(
                icon: Icons.groups_outlined,
                label: course.studentCount == 1
                    ? '1 student'
                    : '${course.studentCount} students',
              ),
            ],
          ),
          if (course.isEnrolled) ...<Widget>[
            SizedBox(height: spacing.lg),
            Container(
              padding: EdgeInsets.all(spacing.md),
              decoration: ShapeDecoration(
                color: colors.surface,
                shape: shapes.controlShape(
                  side: BorderSide(color: colors.border),
                ),
              ),
              child: Row(
                children: <Widget>[
                  ProgressRing(percent: percent, size: 56, strokeWidth: 6),
                  SizedBox(width: spacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '$completedCount of $totalCount completed',
                          style: textTheme.titleSmall?.copyWith(
                            fontFeatures: AppTypography.tabularFigures,
                          ),
                        ),
                        SizedBox(height: spacing.xs / 2),
                        Text(
                          percent >= 100
                              ? 'Course completed'
                              : 'Pick up right where you left off',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({
    required this.label,
    required this.foreground,
    required this.background,
    required this.borderColor,
  });

  final String label;
  final Color foreground;
  final Color background;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: spacing.md,
        vertical: spacing.xs,
      ),
      decoration: ShapeDecoration(
        color: background,
        shape: shapes.pillShape(side: BorderSide(color: borderColor)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: spacing.sm + 2,
        vertical: spacing.xs + 2,
      ),
      decoration: ShapeDecoration(
        color: colors.surface,
        shape: shapes.pillShape(side: BorderSide(color: colors.border)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ExcludeSemantics(
            child: Icon(
              icon,
              size: 14,
              color: iconColor ?? colors.inkSecondary,
            ),
          ),
          SizedBox(width: spacing.xs),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: colors.inkPrimary,
                fontWeight: FontWeight.w600,
                fontFeatures: AppTypography.tabularFigures,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpandableDescription extends StatefulWidget {
  const _ExpandableDescription({
    required this.description,
    required this.onToggleHaptic,
  });

  final String description;
  final VoidCallback onToggleHaptic;

  @override
  State<_ExpandableDescription> createState() => _ExpandableDescriptionState();
}

class _ExpandableDescriptionState extends State<_ExpandableDescription> {
  static const int _collapseThreshold = 180;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final motion = AppMotion.of(context);
    final spacing = AppSpacing.of(context);
    final textTheme = Theme.of(context).textTheme;
    final canCollapse = widget.description.length > _collapseThreshold;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('About this course', style: textTheme.titleMedium),
        SizedBox(height: spacing.xs),
        AnimatedSize(
          duration: AppMotion.resolve(context, motion.normal),
          curve: motion.enterCurve,
          alignment: Alignment.topLeft,
          child: Text(
            widget.description,
            maxLines: canCollapse && !_expanded ? 3 : null,
            overflow: canCollapse && !_expanded
                ? TextOverflow.fade
                : TextOverflow.visible,
            style: textTheme.bodyMedium?.copyWith(color: colors.inkSecondary),
          ),
        ),
        if (canCollapse) ...<Widget>[
          SizedBox(height: spacing.xs),
          TextButton.icon(
            onPressed: () {
              widget.onToggleHaptic();
              setState(() => _expanded = !_expanded);
            },
            style: TextButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: spacing.sm),
            ),
            icon: ExcludeSemantics(
              child: Icon(
                _expanded
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
                size: 18,
              ),
            ),
            label: Text(_expanded ? 'Show less' : 'Read more'),
          ),
        ],
      ],
    );
  }
}

class _CourseActionBar extends StatelessWidget {
  const _CourseActionBar({
    required this.course,
    required this.enrolling,
    required this.togglingBookmark,
    required this.hasAnyCompleted,
    required this.hasUnfinishedUnlocked,
    required this.resumeLessonId,
    required this.onEnroll,
    required this.onOpenLesson,
    required this.onToggleBookmark,
    required this.onOpenChat,
    required this.onOpenReviews,
  });

  final CourseEntity course;
  final bool enrolling;
  final bool togglingBookmark;
  final bool hasAnyCompleted;
  final bool hasUnfinishedUnlocked;
  final String? resumeLessonId;
  final VoidCallback onEnroll;
  final ValueChanged<String> onOpenLesson;
  final VoidCallback onToggleBookmark;
  final VoidCallback onOpenChat;
  final VoidCallback onOpenReviews;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final enrolledLabel = hasUnfinishedUnlocked
        ? (hasAnyCompleted ? 'Resume lesson' : 'Start course')
        : 'Review course';

    return Wrap(
      spacing: spacing.sm,
      runSpacing: spacing.sm,
      children: <Widget>[
        if (!course.isEnrolled)
          ElevatedButton.icon(
            onPressed: enrolling ? null : onEnroll,
            icon: const ExcludeSemantics(
              child: Icon(Icons.school_outlined, size: 18),
            ),
            label: Text(
              enrolling
                  ? 'Enrolling...'
                  : (course.isFree
                        ? 'Enroll free (online)'
                        : 'Enroll (${course.price} BDT)'),
            ),
          )
        else if (resumeLessonId != null)
          ElevatedButton.icon(
            onPressed: () => onOpenLesson(resumeLessonId!),
            icon: ExcludeSemantics(
              child: Icon(
                hasUnfinishedUnlocked
                    ? Icons.play_arrow_rounded
                    : Icons.replay_rounded,
                size: 20,
              ),
            ),
            label: Text(enrolledLabel),
          ),
        OutlinedButton.icon(
          onPressed: togglingBookmark ? null : onToggleBookmark,
          icon: ExcludeSemantics(
            child: Icon(
              course.isBookmarked
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_outline_rounded,
              size: 18,
            ),
          ),
          label: Text(course.isBookmarked ? 'Saved' : 'Save'),
        ),
        OutlinedButton.icon(
          onPressed: onOpenChat,
          icon: const ExcludeSemantics(
            child: Icon(Icons.forum_outlined, size: 18),
          ),
          label: const Text('Discussion'),
        ),
        OutlinedButton.icon(
          onPressed: onOpenReviews,
          icon: const ExcludeSemantics(
            child: Icon(Icons.rate_review_outlined, size: 18),
          ),
          label: const Text('Reviews'),
        ),
      ],
    );
  }
}

class _SyllabusSection extends StatelessWidget {
  const _SyllabusSection({
    required this.course,
    required this.lessons,
    required this.progress,
    required this.nextLessonId,
    required this.onOpenLesson,
    required this.onLockedTap,
  });

  final CourseEntity course;
  final List<LessonEntity> lessons;
  final Map<String, LessonProgress> progress;
  final String? nextLessonId;
  final ValueChanged<String> onOpenLesson;
  final VoidCallback onLockedTap;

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
            Text('Syllabus', style: textTheme.titleLarge),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: spacing.sm + 2,
                vertical: spacing.xs,
              ),
              decoration: ShapeDecoration(
                color: colors.surfaceMuted,
                shape: shapes.pillShape(),
              ),
              child: Text(
                lessons.length == 1
                    ? '1 lesson'
                    : '${lessons.length} lessons',
                style: textTheme.labelSmall?.copyWith(
                  color: colors.inkSecondary,
                  fontFeatures: AppTypography.tabularFigures,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: spacing.md),
        if (lessons.isEmpty)
          const StateEmptyView(
            icon: Icons.article_outlined,
            title: 'No lessons loaded yet',
            message: 'Connect briefly to cache this course curriculum.',
          )
        else
          for (var i = 0; i < lessons.length; i++)
            _TimelineLessonRow(
              index: i,
              isFirst: i == 0,
              isLast: i == lessons.length - 1,
              lesson: lessons[i],
              isEnrolled: course.isEnrolled,
              isNext: course.isEnrolled && lessons[i].id == nextLessonId,
              progress: progress[lessons[i].id],
              onTap: lessons[i].isLocked
                  ? onLockedTap
                  : () => onOpenLesson(lessons[i].id),
            ),
      ],
    );
  }
}

class _TimelineLessonRow extends StatelessWidget {
  const _TimelineLessonRow({
    required this.index,
    required this.isFirst,
    required this.isLast,
    required this.lesson,
    required this.isEnrolled,
    required this.isNext,
    required this.progress,
    required this.onTap,
  });

  final int index;
  final bool isFirst;
  final bool isLast;
  final LessonEntity lesson;
  final bool isEnrolled;
  final bool isNext;
  final LessonProgress? progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    final completed = progress?.isCompleted ?? false;
    final pending = progress?.isPendingSync ?? false;
    final showPreview = lesson.isPreview && !isEnrolled && !completed;
    final typeLabel = _lessonTypeLabel(lesson.type);
    final durationLabel = _formatDuration(lesson.durationSeconds);

    final statusParts = <String>[
      'Lesson ${index + 1}',
      lesson.title,
      typeLabel,
      ?durationLabel,
      if (completed) 'Completed',
      if (!completed && isNext) 'Next up',
      if (showPreview) 'Free preview',
      if (lesson.isLocked) 'Locked, enroll to unlock',
      if (pending) 'Pending sync',
    ];

    final cardColor = lesson.isLocked
        ? colors.surfaceMuted
        : (isNext ? colors.primarySoft : colors.surface);
    final cardBorder = isNext && !lesson.isLocked
        ? colors.primary
        : colors.border;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            width: 32,
            child: Column(
              children: <Widget>[
                Expanded(
                  child: Container(
                    width: 2,
                    color: isFirst ? null : colors.border,
                  ),
                ),
                _TimelineNode(
                  completed: completed,
                  isNext: isNext,
                  isPreview: showPreview,
                  isLocked: lesson.isLocked,
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLast ? null : colors.border,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: spacing.sm),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : spacing.sm),
              child: Semantics(
                button: true,
                label: statusParts.join(', '),
                excludeSemantics: true,
                child: Material(
                  color: cardColor,
                  shape: shapes.controlShape(
                    side: BorderSide(color: cardBorder),
                  ),
                  child: InkWell(
                    onTap: onTap,
                    customBorder: shapes.controlShape(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: spacing.touchTarget,
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(spacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  '${index + 1}'.padLeft(2, '0'),
                                  style: textTheme.labelMedium?.copyWith(
                                    color: lesson.isLocked
                                        ? colors.inkSecondary
                                        : colors.primary,
                                    fontFeatures: AppTypography.tabularFigures,
                                  ),
                                ),
                                SizedBox(width: spacing.sm),
                                Expanded(
                                  child: Text(
                                    lesson.title,
                                    style: textTheme.titleSmall?.copyWith(
                                      color: lesson.isLocked
                                          ? colors.inkSecondary
                                          : colors.inkPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: spacing.xs + 2),
                            Wrap(
                              spacing: spacing.sm,
                              runSpacing: spacing.xs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                _InlineMeta(
                                  icon: _lessonTypeIcon(lesson.type),
                                  label: typeLabel,
                                  color: colors.inkSecondary,
                                ),
                                if (durationLabel != null)
                                  _InlineMeta(
                                    icon: Icons.schedule_rounded,
                                    label: durationLabel,
                                    color: colors.inkSecondary,
                                  ),
                                if (completed)
                                  _StatusTag(
                                    label: 'Done',
                                    icon: Icons.check_circle_outline_rounded,
                                    fg: colors.statusSynced,
                                    bg: colors.statusSyncedSoft,
                                  )
                                else if (showPreview)
                                  _StatusTag(
                                    label: 'Preview',
                                    icon: Icons.visibility_outlined,
                                    fg: colors.accent,
                                    bg: colors.accentSoft,
                                  )
                                else if (lesson.isLocked)
                                  _InlineMeta(
                                    icon: Icons.lock_outline_rounded,
                                    label: 'Enroll to unlock',
                                    color: colors.inkSecondary,
                                  ),
                                if (pending)
                                  const SyncStatusChip(
                                    state: SyncBadgeState.pending,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineNode extends StatelessWidget {
  const _TimelineNode({
    required this.completed,
    required this.isNext,
    required this.isPreview,
    required this.isLocked,
  });

  final bool completed;
  final bool isNext;
  final bool isPreview;
  final bool isLocked;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final shapes = AppShapes.of(context);

    final (Color bg, Color border, IconData icon, Color fg) = completed
        ? (
            colors.statusSynced,
            colors.statusSynced,
            Icons.check_rounded,
            colors.onPrimary,
          )
        : isLocked
        ? (
            colors.surfaceMuted,
            colors.border,
            Icons.lock_outline_rounded,
            colors.inkSecondary,
          )
        : isNext
        ? (
            colors.primarySoft,
            colors.primary,
            Icons.play_arrow_rounded,
            colors.primary,
          )
        : isPreview
        ? (
            colors.accentSoft,
            colors.accent,
            Icons.visibility_outlined,
            colors.accent,
          )
        : (
            colors.surface,
            colors.border,
            Icons.play_arrow_outlined,
            colors.primary,
          );

    return ExcludeSemantics(
      child: Container(
        width: 26,
        height: 26,
        decoration: ShapeDecoration(
          color: bg,
          shape: shapes.pillShape(
            side: BorderSide(color: border, width: isNext ? 2 : 1),
          ),
        ),
        child: Icon(icon, size: 15, color: fg),
      ),
    );
  }
}

class _InlineMeta extends StatelessWidget {
  const _InlineMeta({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ExcludeSemantics(child: Icon(icon, size: 14, color: color)),
        SizedBox(width: spacing.xs),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: color,
            fontFeatures: AppTypography.tabularFigures,
          ),
        ),
      ],
    );
  }
}

class _StatusTag extends StatelessWidget {
  const _StatusTag({
    required this.label,
    required this.icon,
    required this.fg,
    required this.bg,
  });

  final String label;
  final IconData icon;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: spacing.sm,
        vertical: spacing.xs / 2,
      ),
      decoration: ShapeDecoration(
        color: bg,
        shape: shapes.pillShape(side: BorderSide(color: fg)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ExcludeSemantics(child: Icon(icon, size: 12, color: fg)),
          SizedBox(width: spacing.xs),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

String _lessonTypeLabel(String rawType) {
  return switch (rawType.trim().toLowerCase()) {
    'video' => 'Video',
    'audio' => 'Audio',
    'article' || 'text' || 'reading' => 'Article',
    final other when other.isNotEmpty =>
      '${other[0].toUpperCase()}${other.substring(1)}',
    _ => 'Lesson',
  };
}

IconData _lessonTypeIcon(String rawType) {
  return switch (rawType.trim().toLowerCase()) {
    'video' => Icons.ondemand_video_outlined,
    'audio' => Icons.headphones_outlined,
    'article' || 'text' || 'reading' => Icons.article_outlined,
    _ => Icons.menu_book_outlined,
  };
}

String? _formatDuration(int? seconds) {
  if (seconds == null || seconds <= 0) return null;
  if (seconds < 60) {
    return '0:${seconds.toString().padLeft(2, '0')}';
  }
  final totalMinutes = seconds ~/ 60;
  if (totalMinutes < 60) {
    return '$totalMinutes min';
  }
  final hours = totalMinutes ~/ 60;
  final mins = totalMinutes % 60;
  return mins == 0 ? '${hours}h' : '${hours}h ${mins}m';
}
