import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_tokens.dart';
import '../shared/course_card.dart';
import '../shared/state_views.dart';
import '../state/courses_notifier.dart';

/// Purchased-first courses tab with local filters (`In Progress`, `Completed`, `Saved Offline`).
class MyCoursesScreen extends ConsumerWidget {
  const MyCoursesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(myCourseFilterProvider);
    final coursesAsync = ref.watch(myCoursesProvider);
    final spacing = AppSpacing.of(context);
    final textTheme = Theme.of(context).textTheme;

    return RefreshIndicator(
      onRefresh: () => ref.read(myCoursesProvider.notifier).refresh(),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: EdgeInsets.all(spacing.lg),
            children: <Widget>[
              Text('My Courses', style: textTheme.headlineMedium),
              SizedBox(height: spacing.md),
              Wrap(
                spacing: spacing.sm,
                runSpacing: spacing.sm,
                children: <Widget>[
                  ChoiceChip(
                    label: const Text('In progress'),
                    selected: filter == MyCourseFilter.inProgress,
                    onSelected: (_) => ref
                        .read(myCourseFilterProvider.notifier)
                        .setFilter(MyCourseFilter.inProgress),
                  ),
                  ChoiceChip(
                    label: const Text('Completed'),
                    selected: filter == MyCourseFilter.completed,
                    onSelected: (_) => ref
                        .read(myCourseFilterProvider.notifier)
                        .setFilter(MyCourseFilter.completed),
                  ),
                  ChoiceChip(
                    label: const Text('Saved offline'),
                    selected: filter == MyCourseFilter.savedOffline,
                    onSelected: (_) => ref
                        .read(myCourseFilterProvider.notifier)
                        .setFilter(MyCourseFilter.savedOffline),
                  ),
                ],
              ),
              SizedBox(height: spacing.lg),
              coursesAsync.when(
                loading: () => const StateSkeletonList(),
                error: (err, _) => StateErrorView(
                  error: err,
                  onRetry: () => ref.invalidate(myCoursesProvider),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return StateEmptyView(
                      icon: Icons.menu_book_outlined,
                      title: 'No enrolled courses yet',
                      message: 'Explore courses and enroll to save them here.',
                      actionLabel: 'Browse courses',
                      onAction: () => context.go('/explore'),
                    );
                  }
                  final filtered = items.where((item) => switch (filter) {
                    MyCourseFilter.inProgress => !item.isCompleted,
                    MyCourseFilter.completed => item.isCompleted,
                    MyCourseFilter.savedOffline =>
                      item.totalLessons > 0 || item.hasPendingSync,
                  }).toList(growable: false);

                  if (filtered.isEmpty) {
                    return StateEmptyView(
                      icon: Icons.filter_alt_off_outlined,
                      title: 'Nothing matches this filter',
                      message: 'Try clearing the filter to see all enrolled courses.',
                      actionLabel: 'Show in progress',
                      onAction: () => ref
                          .read(myCourseFilterProvider.notifier)
                          .setFilter(MyCourseFilter.inProgress),
                    );
                  }

                  return Column(
                    children: <Widget>[
                      for (final item in filtered) ...<Widget>[
                        CourseSummaryCard(
                          course: item.course,
                          progressPercent: item.percent,
                          hasPendingSync: item.hasPendingSync,
                          onTap: () => context.push('/course/${item.course.id}'),
                        ),
                        SizedBox(height: spacing.md),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
