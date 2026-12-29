import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/app_strings.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../core/errors/result.dart';
import '../../domain/entities/course.dart';
import '../shared/course_card.dart';
import '../shared/progress_ring.dart';
import '../shared/state_views.dart';
import '../shared/study_top_bar.dart';
import '../state/app_providers.dart';
import '../state/courses_notifier.dart';
import '../state/preferences_notifier.dart';

/// Minimalist purchased-first courses tab with lazy SliverList rendering.
class MyCoursesScreen extends ConsumerStatefulWidget {
  const MyCoursesScreen({super.key});

  @override
  ConsumerState<MyCoursesScreen> createState() => _MyCoursesScreenState();
}

class _MyCoursesScreenState extends ConsumerState<MyCoursesScreen> {
  bool _showAll = false;

  void _selectFilter(MyCourseFilter filter) {
    fireHaptic(context, ref, (h) => h.select);
    setState(() => _showAll = false);
    ref.read(myCourseFilterProvider.notifier).setFilter(filter);
  }

  void _selectAll() {
    fireHaptic(context, ref, (h) => h.select);
    setState(() => _showAll = true);
  }

  Future<void> _toggleBookmark(String courseId) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    fireHaptic(context, ref, (h) => h.commit);
    final res = await ref
        .read(learningRepositoryProvider)
        .toggleBookmark(courseId);
    if (!mounted) return;
    switch (res) {
      case Ok<bool>():
        ref.invalidate(myCoursesProvider);
        ref.invalidate(catalogProvider);
      case Err<bool>(:final failure):
        messenger?.showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final filter = ref.watch(myCourseFilterProvider);
    final coursesAsync = ref.watch(myCoursesProvider);
    final catalogAsync = ref.watch(catalogProvider);
    final spacing = AppSpacing.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: <Widget>[
        StudyTopBar(
          title: s.myCoursesTitle,
          subtitle: s.myCoursesSubtitle,
          showBack: false,
          actions: <Widget>[
            StudyCircleIconButton(
              icon: Icons.history_rounded,
              tooltip: 'Watch history',
              onPressed: () {
                fireHaptic(context, ref, (h) => h.select);
                unawaited(context.push('/history'));
              },
            ),
            StudyCircleIconButton(
              icon: Icons.bookmark_outline_rounded,
              tooltip: 'Bookmarks',
              onPressed: () {
                fireHaptic(context, ref, (h) => h.select);
                unawaited(context.push('/bookmarks'));
              },
            ),
          ],
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => ref.read(myCoursesProvider.notifier).refresh(),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: coursesAsync.when(
                    loading: () => const <Widget>[
                      SliverToBoxAdapter(child: StateSkeletonList(itemCount: 3)),
                    ],
                    error: (err, _) => <Widget>[
                      SliverToBoxAdapter(
                        child: StateErrorView(
                          error: err,
                          onRetry: () => ref.invalidate(myCoursesProvider),
                        ),
                      ),
                    ],
                    data: (items) {
                      if (items.isEmpty) {
                        final suggestions =
                            (catalogAsync.value ?? const <CourseEntity>[])
                                .take(4)
                                .toList(growable: false);
                        if (suggestions.isEmpty) {
                          return <Widget>[
                            SliverToBoxAdapter(
                              child: StateEmptyView(
                                icon: Icons.menu_book_outlined,
                                title: 'No enrolled courses yet',
                                message:
                                    'Explore courses and enroll to save them here for offline study.',
                                actionLabel: 'Browse courses',
                                onAction: () => context.go('/explore'),
                              ),
                            ),
                          ];
                        }
                        return <Widget>[
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              spacing.lg,
                              spacing.sm,
                              spacing.lg,
                              spacing.md,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    s.nothingEnrolledYet,
                                    style: textTheme.titleLarge,
                                  ),
                                  SizedBox(height: spacing.xs / 2),
                                  Text(
                                    s.tapCourseToPreview,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.of(context).inkSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              spacing.lg,
                              0,
                              spacing.lg,
                              spacing.dockBottomClearance + spacing.md,
                            ),
                            sliver: SliverList.separated(
                              itemCount: suggestions.length,
                              separatorBuilder: (_, _) =>
                                  SizedBox(height: spacing.md),
                              itemBuilder: (context, index) {
                                final course = suggestions[index];
                                return CourseSummaryCard(
                                  course: course,
                                  onTap: () => unawaited(
                                    context.push('/course/${course.id}'),
                                  ),
                                  onToggleBookmark: () =>
                                      unawaited(_toggleBookmark(course.id)),
                                );
                              },
                            ),
                          ),
                        ];
                      }

                      final inProgressCount =
                          items.where((i) => !i.isCompleted).length;
                      final completedCount =
                          items.where((i) => i.isCompleted).length;
                      final savedOfflineCount = items
                          .where((i) => i.totalLessons > 0 || i.hasPendingSync)
                          .length;
                      final filtered = _showAll
                          ? items
                          : items
                                .where((item) => switch (filter) {
                                  MyCourseFilter.inProgress =>
                                    !item.isCompleted,
                                  MyCourseFilter.completed => item.isCompleted,
                                  MyCourseFilter.savedOffline =>
                                    item.totalLessons > 0 ||
                                        item.hasPendingSync,
                                })
                                .toList(growable: false);

                      return <Widget>[
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            spacing.lg,
                            spacing.sm,
                            spacing.lg,
                            spacing.md,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                _OverallProgressSummary(
                                  strings: s,
                                  items: items,
                                  completedCourses: completedCount,
                                ),
                                SizedBox(height: spacing.lg),
                                _FilterPillRow(
                                  strings: s,
                                  selectedFilter: _showAll ? null : filter,
                                  inProgressCount: inProgressCount,
                                  completedCount: completedCount,
                                  savedOfflineCount: savedOfflineCount,
                                  allCount: items.length,
                                  onSelectFilter: _selectFilter,
                                  onSelectAll: _selectAll,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (filtered.isEmpty)
                          SliverToBoxAdapter(
                            child: StateEmptyView(
                              icon: Icons.filter_alt_off_outlined,
                              title: 'Nothing matches this filter',
                              message:
                                  'Try showing all enrolled courses to see everything saved locally.',
                              actionLabel: 'Show all enrolled',
                              onAction: _selectAll,
                            ),
                          )
                        else
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              spacing.lg,
                              spacing.xs,
                              spacing.lg,
                              spacing.dockBottomClearance + spacing.md,
                            ),
                            sliver: SliverList.separated(
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  SizedBox(height: spacing.md),
                              itemBuilder: (context, index) {
                                final item = filtered[index];
                                return CourseSummaryCard(
                                  course: item.course,
                                  progressPercent: item.percent,
                                  onTap: () => unawaited(
                                    context.push('/course/${item.course.id}'),
                                  ),
                                  onToggleBookmark: () => unawaited(
                                    _toggleBookmark(item.course.id),
                                  ),
                                );
                              },
                            ),
                          ),
                      ];
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _OverallProgressSummary extends StatelessWidget {
  const _OverallProgressSummary({
    required this.strings,
    required this.items,
    required this.completedCourses,
  });

  final AppStrings strings;
  final List<EnrolledCourseItem> items;
  final int completedCourses;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    final totalCompleted =
        items.fold<int>(0, (sum, i) => sum + i.completedLessons);
    final totalLessons = items.fold<int>(
      0,
      (sum, i) =>
          sum + (i.totalLessons > 0 ? i.totalLessons : i.course.lessonCount),
    );
    final overallPercent = totalLessons > 0
        ? ((totalCompleted / totalLessons) * 100).round().clamp(0, 100)
        : 0;

    final activeCourses = (items.length - completedCourses).clamp(0, items.length);

    return Container(
      padding: EdgeInsets.all(spacing.lg),
      decoration: ShapeDecoration(
        color: colors.primarySoft,
        shape: shapes.cardShape(),
      ),
      child: Row(
        children: <Widget>[
          ProgressRing(percent: overallPercent, size: 68, strokeWidth: 6.5),
          SizedBox(width: spacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  strings.overallProgress,
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: spacing.xs / 2),
                Text(
                  '$totalCompleted / $totalLessons',
                  style: textTheme.headlineMedium?.copyWith(
                    fontFeatures: AppTypography.tabularFigures,
                  ),
                ),
                SizedBox(height: spacing.xs / 2),
                Text(
                  strings.activeSummary(completedCourses, activeCourses),
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.inkSecondary,
                    fontFeatures: AppTypography.tabularFigures,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPillRow extends StatelessWidget {
  const _FilterPillRow({
    required this.strings,
    required this.selectedFilter,
    required this.inProgressCount,
    required this.completedCount,
    required this.savedOfflineCount,
    required this.allCount,
    required this.onSelectFilter,
    required this.onSelectAll,
  });

  final AppStrings strings;
  final MyCourseFilter? selectedFilter;
  final int inProgressCount;
  final int completedCount;
  final int savedOfflineCount;
  final int allCount;
  final ValueChanged<MyCourseFilter> onSelectFilter;
  final VoidCallback onSelectAll;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          _CountFilterPill(
            label: strings.inProgress,
            count: inProgressCount,
            selected: selectedFilter == MyCourseFilter.inProgress,
            onTap: () => onSelectFilter(MyCourseFilter.inProgress),
          ),
          SizedBox(width: spacing.sm),
          _CountFilterPill(
            label: strings.completed,
            count: completedCount,
            selected: selectedFilter == MyCourseFilter.completed,
            onTap: () => onSelectFilter(MyCourseFilter.completed),
          ),
          SizedBox(width: spacing.sm),
          _CountFilterPill(
            label: strings.filterSaved,
            count: savedOfflineCount,
            selected: selectedFilter == MyCourseFilter.savedOffline,
            onTap: () => onSelectFilter(MyCourseFilter.savedOffline),
          ),
          SizedBox(width: spacing.sm),
          _CountFilterPill(
            label: strings.filterAll,
            count: allCount,
            selected: selectedFilter == null,
            onTap: onSelectAll,
          ),
        ],
      ),
    );
  }
}

class _CountFilterPill extends StatelessWidget {
  const _CountFilterPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;
    final fg = selected ? colors.onPrimary : colors.inkPrimary;
    final bg = selected ? colors.primary : colors.surfaceMuted;

    return Semantics(
      button: true,
      selected: selected,
      label: '$label, $count courses',
      child: Material(
        color: bg,
        shape: shapes.pillShape(),
        child: InkWell(
          onTap: onTap,
          customBorder: shapes.pillShape(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: spacing.touchTarget),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: spacing.md,
                vertical: spacing.sm,
              ),
              child: ExcludeSemantics(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      label,
                      style: textTheme.labelLarge?.copyWith(
                        color: fg,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    SizedBox(width: spacing.xs + 2),
                    Text(
                      '$count',
                      style: textTheme.labelSmall?.copyWith(
                        color: selected ? colors.onPrimary : colors.inkSecondary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: AppTypography.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
