import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/progress.dart';
import 'sync_status_chip.dart';

/// Editorial Daylight Study course card with category wash strip and progress bar.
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
        shape: shapes.cardShape(side: BorderSide(color: colors.border)),
        child: InkWell(
          onTap: onTap,
          customBorder: shapes.cardShape(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Subtle category-tinted editorial header band (zero offline image flicker).
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: spacing.lg,
                  vertical: spacing.md,
                ),
                decoration: BoxDecoration(
                  color: wash,
                  borderRadius: BorderRadius.vertical(
                    top: shapes.cardRadius.topLeft,
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: spacing.sm + 2,
                        vertical: spacing.xs,
                      ),
                      decoration: ShapeDecoration(
                        color: colors.surface,
                        shape: shapes.pillShape(
                          side: BorderSide(color: colors.border),
                        ),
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
                    if (!hasPendingSync)
                      Flexible(
                        child: Text(
                          course.level,
                          style: textTheme.labelSmall?.copyWith(
                            color: colors.inkSecondary,
                          ),
                        ),
                      ),
                    const Spacer(),
                    if (hasPendingSync) ...<Widget>[
                      const SyncStatusChip(state: SyncBadgeState.pending),
                      if (onToggleBookmark != null) SizedBox(width: spacing.xs),
                    ],
                    if (onToggleBookmark != null)
                      Semantics(
                        button: true,
                        label: course.isBookmarked ? 'Remove bookmark' : 'Save course',
                        child: InkWell(
                          onTap: onToggleBookmark,
                          customBorder: shapes.pillShape(),
                          child: Padding(
                            padding: EdgeInsets.all(spacing.xs),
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
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.all(spacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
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
                                minHeight: 8,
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
                            style: textTheme.labelMedium?.copyWith(
                              color: colors.inkPrimary,
                              fontFeatures: AppTypography.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
