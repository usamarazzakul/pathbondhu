import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/progress.dart';
import 'sync_status_chip.dart';

/// Daylight Study course card with hairline border and local progress bar.
class CourseSummaryCard extends StatelessWidget {
  const CourseSummaryCard({
    super.key,
    required this.course,
    required this.onTap,
    this.progressPercent,
    this.hasPendingSync = false,
  });

  final CourseEntity course;
  final VoidCallback onTap;
  final int? progressPercent;
  final bool hasPendingSync;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      label: '${course.title} by ${course.instructorName}',
      child: Material(
        color: colors.surface,
        shape: shapes.cardShape(side: BorderSide(color: colors.border)),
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
                      padding: EdgeInsets.symmetric(
                        horizontal: spacing.sm,
                        vertical: spacing.xs,
                      ),
                      decoration: ShapeDecoration(
                        color: colors.primarySoft,
                        shape: shapes.pillShape(),
                      ),
                      child: Text(
                        course.category,
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (hasPendingSync)
                      const SyncStatusChip(state: SyncBadgeState.pending)
                    else
                      Text(
                        '${course.lessonCount} lessons',
                        style: textTheme.labelSmall?.copyWith(
                          fontFeatures: AppTypography.tabularFigures,
                        ),
                      ),
                  ],
                ),
                SizedBox(height: spacing.md),
                Text(course.title, style: textTheme.titleMedium),
                SizedBox(height: spacing.xs),
                Text(
                  course.instructorName.isEmpty
                      ? course.level
                      : '${course.instructorName} · ${course.level}',
                  style: textTheme.bodySmall,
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
                              colors.primary,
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
        ),
      ),
    );
  }
}
