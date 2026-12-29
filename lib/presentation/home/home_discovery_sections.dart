import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/app_strings.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../domain/entities/course.dart';
import '../shared/course_card.dart';

/// Computes featured (highest-rated) and popular (most-enrolled) slices cleanly
/// from the already-cached catalog without extra network calls.
({List<CourseEntity> featured, List<CourseEntity> popular}) splitDiscovery(
  List<CourseEntity> catalog, {
  Set<String> excludeIds = const <String>{},
}) {
  final pool = excludeIds.isEmpty
      ? catalog
      : catalog.where((c) => !excludeIds.contains(c.id)).toList(growable: false);
  final source = pool.isNotEmpty ? pool : catalog;

  final featured = List<CourseEntity>.of(source)
    ..sort((a, b) {
      final r = (b.ratingAverage ?? 0).compareTo(a.ratingAverage ?? 0);
      if (r != 0) return r;
      final s = b.studentCount.compareTo(a.studentCount);
      if (s != 0) return s;
      return a.id.compareTo(b.id);
    });

  final popular = List<CourseEntity>.of(source)
    ..sort((a, b) {
      final s = b.studentCount.compareTo(a.studentCount);
      if (s != 0) return s;
      final r = (b.ratingAverage ?? 0).compareTo(a.ratingAverage ?? 0);
      if (r != 0) return r;
      return a.id.compareTo(b.id);
    });

  return (
    featured: featured.take(5).toList(growable: false),
    popular: popular.take(4).toList(growable: false),
  );
}

/// Editorial horizontal Featured Courses rail used on Home.
class FeaturedCoursesRail extends ConsumerWidget {
  const FeaturedCoursesRail({
    super.key,
    required this.courses,
    required this.onSeeAll,
    required this.onToggleBookmark,
  });

  final List<CourseEntity> courses;
  final VoidCallback onSeeAll;
  final ValueChanged<String> onToggleBookmark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (courses.isEmpty) return const SizedBox.shrink();
    final s = ref.watch(stringsProvider);
    final spacing = AppSpacing.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.symmetric(horizontal: spacing.lg),
          child: Row(
            children: <Widget>[
              Expanded(child: Text(s.featuredCourses, style: textTheme.titleLarge)),
              TextButton(onPressed: onSeeAll, child: Text(s.seeAll)),
            ],
          ),
        ),
        SizedBox(height: spacing.xs),
        SizedBox(
          height: 176,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: spacing.lg),
            itemCount: courses.length,
            separatorBuilder: (_, _) => SizedBox(width: spacing.md),
            itemBuilder: (context, index) => _FeaturedCourseTile(
              course: courses[index],
              onTap: () => unawaited(context.push('/course/${courses[index].id}')),
              onToggleBookmark: () => onToggleBookmark(courses[index].id),
            ),
          ),
        ),
      ],
    );
  }
}

class _FeaturedCourseTile extends StatelessWidget {
  const _FeaturedCourseTile({
    required this.course,
    required this.onTap,
    required this.onToggleBookmark,
  });

  final CourseEntity course;
  final VoidCallback onTap;
  final VoidCallback onToggleBookmark;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;
    final wash = colors.washForCategory(course.category);

    return Semantics(
      button: true,
      label: 'Featured: ${course.title} by ${course.instructorName}',
      child: SizedBox(
        width: 248,
        child: Material(
          color: wash,
          shape: shapes.cardShape(),
          child: InkWell(
            onTap: onTap,
            customBorder: shapes.cardShape(),
            child: Padding(
              padding: EdgeInsets.all(spacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 36,
                        height: 36,
                        decoration: ShapeDecoration(
                          color: colors.surface,
                          shape: shapes.controlShape(),
                        ),
                        child: ExcludeSemantics(
                          child: Icon(
                            iconForCategory(course.category),
                            size: 18,
                            color: colors.primary,
                          ),
                        ),
                      ),
                      SizedBox(width: spacing.sm),
                      Expanded(
                        child: Text(
                          course.category,
                          style: textTheme.labelSmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: onToggleBookmark,
                        customBorder: shapes.pillShape(),
                        child: SizedBox(
                          width: 36,
                          height: 36,
                          child: Icon(
                            course.isBookmarked
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_outline_rounded,
                            size: 19,
                            color: course.isBookmarked
                                ? colors.primary
                                : colors.inkSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: spacing.md),
                  Expanded(
                    child: Text(
                      course.title,
                      style: textTheme.titleMedium,
                      maxLines: 2,
                    ),
                  ),
                  Row(
                    children: <Widget>[
                      if (course.ratingAverage != null) ...<Widget>[
                        ExcludeSemantics(
                          child: Icon(
                            Icons.star_rounded,
                            size: 15,
                            color: colors.accent,
                          ),
                        ),
                        SizedBox(width: spacing.xs / 2),
                        Text(
                          course.ratingAverage!.toStringAsFixed(1),
                          style: textTheme.labelSmall?.copyWith(
                            color: colors.inkPrimary,
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTypography.tabularFigures,
                          ),
                        ),
                        SizedBox(width: spacing.sm),
                      ],
                      Text(
                        course.lessonCount == 1
                            ? '1 lesson'
                            : '${course.lessonCount} lessons',
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.inkSecondary,
                          fontFeatures: AppTypography.tabularFigures,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        course.isFree ? 'Free' : '${course.price} BDT',
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTypography.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
