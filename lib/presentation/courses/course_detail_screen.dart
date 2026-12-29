import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/errors/result.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/progress.dart';
import '../shared/state_views.dart';
import '../shared/sync_status_chip.dart';
import '../state/app_providers.dart';
import '../state/courses_notifier.dart';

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

/// Course overview + ordered lesson list with local progress and bookmark toggle.
class CourseDetailScreen extends ConsumerWidget {
  const CourseDetailScreen({super.key, required this.courseId});

  final String courseId;

  Future<void> _enroll(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final res = await ref.read(learningRepositoryProvider).enrollInCourse(courseId);
    if (!context.mounted) return;
    switch (res) {
      case Ok<void>():
        ref.invalidate(courseDetailProvider(courseId));
        ref.invalidate(myCoursesProvider);
        messenger.showSnackBar(const SnackBar(content: Text('Enrolled!')));
      case Err<void>(:final failure):
        messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  Future<void> _toggleBookmark(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final res = await ref.read(learningRepositoryProvider).toggleBookmark(courseId);
    if (!context.mounted) return;
    if (res case Ok<bool>(:final value)) {
      ref.invalidate(courseDetailProvider(courseId));
      messenger.showSnackBar(
        SnackBar(
          content: Text(value ? 'Saved to bookmarks (queued to sync)' : 'Bookmark removed'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(courseDetailProvider(courseId));
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Course')),
      body: detailAsync.when(
        loading: () => const StateSkeletonList(),
        error: (err, _) => StateErrorView(
          error: err,
          onRetry: () => ref.invalidate(courseDetailProvider(courseId)),
        ),
        data: (bundle) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: EdgeInsets.all(spacing.lg),
              children: <Widget>[
                Text(bundle.course.title, style: textTheme.headlineMedium),
                SizedBox(height: spacing.xs),
                Text(
                  '${bundle.course.instructorName} · ${bundle.course.level}',
                  style: textTheme.bodySmall,
                ),
                SizedBox(height: spacing.md),
                Text(bundle.course.description, style: textTheme.bodyMedium),
                SizedBox(height: spacing.lg),
                Wrap(
                  spacing: spacing.sm,
                  runSpacing: spacing.sm,
                  children: <Widget>[
                    if (!bundle.course.isEnrolled)
                      ElevatedButton(
                        onPressed: () => _enroll(context, ref),
                        child: Text(
                          bundle.course.isFree
                              ? 'Enroll free (online)'
                              : 'Enroll (${bundle.course.price} BDT)',
                        ),
                      ),
                    OutlinedButton.icon(
                      onPressed: () => _toggleBookmark(context, ref),
                      icon: Icon(
                        bundle.course.isBookmarked
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_outline_rounded,
                      ),
                      label: Text(bundle.course.isBookmarked ? 'Saved' : 'Save'),
                    ),
                  ],
                ),
                SizedBox(height: spacing.xl),
                Text('Lessons (${bundle.lessons.length})', style: textTheme.titleLarge),
                SizedBox(height: spacing.md),
                if (bundle.lessons.isEmpty)
                  const StateEmptyView(
                    icon: Icons.article_outlined,
                    title: 'No lessons loaded yet',
                    message: 'Connect briefly to cache this course curriculum.',
                  )
                else
                  for (final lesson in bundle.lessons) ...<Widget>[
                    _LessonRow(
                      courseId: courseId,
                      lesson: lesson,
                      progress: bundle.progress[lesson.id],
                      colors: colors,
                      shapes: shapes,
                      spacing: spacing,
                    ),
                    SizedBox(height: spacing.sm),
                  ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LessonRow extends StatelessWidget {
  const _LessonRow({
    required this.courseId,
    required this.lesson,
    required this.progress,
    required this.colors,
    required this.shapes,
    required this.spacing,
  });

  final String courseId;
  final LessonEntity lesson;
  final LessonProgress? progress;
  final AppColors colors;
  final AppShapes shapes;
  final AppSpacing spacing;

  @override
  Widget build(BuildContext context) {
    final completed = progress?.isCompleted ?? false;
    final pending = progress?.isPendingSync ?? false;
    return Material(
      color: colors.surface,
      shape: shapes.controlShape(side: BorderSide(color: colors.border)),
      child: ListTile(
        minVerticalPadding: spacing.md,
        leading: Icon(
          completed
              ? Icons.check_circle_rounded
              : (lesson.isLocked ? Icons.lock_outline : Icons.play_circle_outline),
          color: completed ? colors.statusSynced : colors.primary,
        ),
        title: Text(lesson.title),
        subtitle: Text(lesson.type),
        trailing: pending
            ? const SyncStatusChip(state: SyncBadgeState.pending)
            : null,
        onTap: lesson.isLocked
            ? null
            : () => context.push('/lesson/$courseId/${lesson.id}'),
      ),
    );
  }
}
