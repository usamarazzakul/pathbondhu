import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../domain/entities/course.dart';

/// Minimalist Quiet Study Notebook course card with flat tonal surface and
/// subtle left accent rule instead of nested bordered header boxes.
class CourseSummaryCard extends StatelessWidget {
  const CourseSummaryCard({
    super.key,
    required this.course,
    required this.onTap,
    this.progressPercent,
    this.hasPendingSync = false,
    this.onToggleBookmark,
  });

  final CourseEntity course;
  final VoidCallback onTap;
  final int? progressPercent;
  final bool hasPendingSync;
  final VoidCallback? onToggleBookmark;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;
    final wash = colors.washForCategory(course.category);

    return Semantics(
      button: true,
      label: '${course.title} by ${course.instructorName}',
      child: Material(
        color: colors.surface,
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
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: spacing.sm,
                        vertical: spacing.xs / 2 + 1,
                      ),
                      decoration: ShapeDecoration(
                        color: wash,
                        shape: shapes.pillShape(),
                      ),
                      child: Text(
                        course.category,
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.inkPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    SizedBox(width: spacing.sm),
                    Expanded(
                      child: Text(
                        course.level,
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.inkSecondary,
                        ),
                      ),
                    ),
                    if (onToggleBookmark != null)
                      Semantics(
                        button: true,
                        label: course.isBookmarked
                            ? 'Remove bookmark'
                            : 'Save course',
                        child: InkWell(
                          onTap: onToggleBookmark,
                          customBorder: shapes.pillShape(),
                          child: SizedBox(
                            width: 40,
                            height: 40,
                            child: Center(
                              child: Icon(
                                course.isBookmarked
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_outline_rounded,
                                size: 20,
                                color: course.isBookmarked
                                    ? colors.primary
                                    : colors.inkSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                SizedBox(height: spacing.xs + 2),
                Text(course.title, style: textTheme.titleMedium),
                SizedBox(height: spacing.xs),
                Wrap(
                  spacing: spacing.md,
                  runSpacing: spacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      course.instructorName.isEmpty
                          ? 'Instructor'
                          : course.instructorName,
                      style: textTheme.bodySmall,
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        ExcludeSemantics(
                          child: Icon(
                            Icons.menu_book_outlined,
                            size: 14,
                            color: colors.inkSecondary,
                          ),
                        ),
                        SizedBox(width: spacing.xs),
                        Text(
                          course.lessonCount == 1
                              ? '1 lesson'
                              : '${course.lessonCount} lessons',
                          style: textTheme.bodySmall?.copyWith(
                            fontFeatures: AppTypography.tabularFigures,
                          ),
                        ),
                      ],
                    ),
                    if (course.ratingAverage != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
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
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.inkPrimary,
                              fontWeight: FontWeight.w600,
                              fontFeatures: AppTypography.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                    if (progressPercent == null)
                      Text(
                        course.isFree ? 'Free' : '${course.price} BDT',
                        style: textTheme.labelMedium?.copyWith(
                          color: colors.primary,
                          fontFeatures: AppTypography.tabularFigures,
                        ),
                      ),
                  ],
                ),
                if (progressPercent != null) ...<Widget>[
                  SizedBox(height: spacing.md),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: ClipRRect(
                          borderRadius: shapes.pillRadius,
                          child: LinearProgressIndicator(
                            value: (progressPercent! / 100).clamp(0.0, 1.0),
                            minHeight: 5,
                            backgroundColor: colors.surfaceMuted,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              progressPercent! >= 100
                                  ? colors.statusSynced
                                  : colors.primary,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: spacing.sm),
                      Text(
                        '$progressPercent%',
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.inkSecondary,
                          fontWeight: FontWeight.w600,
                          fontFeatures: AppTypography.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
