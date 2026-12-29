import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/l10n/app_strings.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../domain/entities/course.dart';

/// Deterministic category icon so cards are scannable at a glance offline.
IconData iconForCategory(String category) {
  final c = category.toLowerCase();
  if (c.contains('program') || c.contains('code') || c.contains('dev') || c.contains('flutter') || c.contains('algo')) {
    return Icons.code_rounded;
  }
  if (c.contains('design') || c.contains('ui') || c.contains('ux') || c.contains('art')) {
    return Icons.draw_rounded;
  }
  if (c.contains('data') || c.contains('math') || c.contains('stat') || c.contains('ai') || c.contains('ml')) {
    return Icons.analytics_outlined;
  }
  if (c.contains('lang') || c.contains('english') || c.contains('bangla') || c.contains('write')) {
    return Icons.translate_rounded;
  }
  if (c.contains('business') || c.contains('market') || c.contains('finance')) {
    return Icons.trending_up_rounded;
  }
  if (c.contains('science') || c.contains('physic') || c.contains('chem') || c.contains('bio')) {
    return Icons.science_outlined;
  }
  return Icons.menu_book_rounded;
}

/// Crafted Quiet Study Notebook course card with a category emblem tile,
/// clear scannable hierarchy, tabular metrics, and smooth subtle depth.
class CourseSummaryCard extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;
    final wash = colors.washForCategory(course.category);
    final isDone = (progressPercent ?? 0) >= 100;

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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // Tonal category emblem tile — instant offline visual anchor.
                    Container(
                      width: 48,
                      height: 48,
                      decoration: ShapeDecoration(
                        color: wash,
                        shape: shapes.controlShape(),
                      ),
                      child: ExcludeSemantics(
                        child: Icon(
                          iconForCategory(course.category),
                          size: 22,
                          color: isDone ? colors.statusSynced : colors.primary,
                        ),
                      ),
                    ),
                    SizedBox(width: spacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Wrap(
                            spacing: spacing.sm,
                            runSpacing: spacing.xs / 2,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              Text(
                                course.category,
                                style: textTheme.labelSmall?.copyWith(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                course.level,
                                style: textTheme.labelSmall?.copyWith(
                                  color: colors.inkSecondary,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: spacing.xs / 2),
                          Text(
                            course.title,
                            style: textTheme.titleMedium,
                          ),
                          SizedBox(height: spacing.xs / 2),
                          Text(
                            course.instructorName.isEmpty
                                ? 'Instructor'
                                : course.instructorName,
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (onToggleBookmark != null)
                      Semantics(
                        button: true,
                        label: course.isBookmarked
                            ? 'Remove bookmark'
                            : 'Save course',
                        child: Material(
                          color: course.isBookmarked
                              ? colors.primarySoft
                              : colors.surfaceMuted,
                          shape: shapes.pillShape(),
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
                                  size: 19,
                                  color: course.isBookmarked
                                      ? colors.primary
                                      : colors.inkSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                SizedBox(height: spacing.md),
                if (progressPercent != null) ...<Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: ClipRRect(
                          borderRadius: shapes.pillRadius,
                          child: LinearProgressIndicator(
                            value: (progressPercent! / 100).clamp(0.0, 1.0),
                            minHeight: 6,
                            backgroundColor: colors.surfaceMuted,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isDone ? colors.statusSynced : colors.primary,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: spacing.md),
                      if (isDone) ...<Widget>[
                        ExcludeSemantics(
                          child: Icon(
                            Icons.check_circle_rounded,
                            size: 14,
                            color: colors.statusSynced,
                          ),
                        ),
                        SizedBox(width: spacing.xs),
                        Text(
                          s.done,
                          style: textTheme.labelSmall?.copyWith(
                            color: colors.statusSynced,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ] else
                        Text(
                          '$progressPercent%',
                          style: textTheme.labelMedium?.copyWith(
                            color: colors.inkPrimary,
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTypography.tabularFigures,
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: spacing.sm),
                ],
                Row(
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
                      s.lessonCount(course.lessonCount),
                      style: textTheme.labelSmall?.copyWith(
                        color: colors.inkSecondary,
                        fontFeatures: AppTypography.tabularFigures,
                      ),
                    ),
                    if (course.ratingAverage != null) ...<Widget>[
                      SizedBox(width: spacing.md),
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
                    ],
                    const Spacer(),
                    if (progressPercent == null)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: spacing.sm + 2,
                          vertical: spacing.xs / 2 + 1,
                        ),
                        decoration: ShapeDecoration(
                          color: course.isFree
                              ? colors.primarySoft
                              : colors.surfaceMuted,
                          shape: shapes.pillShape(),
                        ),
                        child: Text(
                          course.isFree ? s.free : '${course.price} BDT',
                          style: textTheme.labelSmall?.copyWith(
                            color: course.isFree
                                ? colors.primary
                                : colors.inkPrimary,
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTypography.tabularFigures,
                          ),
                        ),
                      )
                    else
                      ExcludeSemantics(
                        child: Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: colors.inkSecondary,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
