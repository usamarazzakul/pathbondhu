import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/network/connectivity_service.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/progress.dart';
import '../shared/course_card.dart';
import '../shared/state_views.dart';
import '../shared/sync_status_chip.dart';
import '../state/app_providers.dart';
import '../state/auth_notifier.dart';
import '../state/courses_notifier.dart';

/// Instant-open cached Home screen featuring the 1-tap Continue Learning card.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider.select((s) => s.value));
    final pending = ref.watch(pendingSyncCountProvider).value ?? 0;
    final online = ref.watch(isOnlineProvider).value ?? true;
    final coursesAsync = ref.watch(myCoursesProvider);
    final spacing = AppSpacing.of(context);
    final textTheme = Theme.of(context).textTheme;

    final badgeState = !online
        ? SyncBadgeState.offline
        : (pending > 0 ? SyncBadgeState.pending : SyncBadgeState.synced);

    return RefreshIndicator(
      onRefresh: () => ref.read(myCoursesProvider.notifier).refresh(),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: EdgeInsets.all(spacing.lg),
            children: <Widget>[
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: spacing.sm,
                runSpacing: spacing.sm,
                children: <Widget>[
                  Text(
                    user == null || user.name.isEmpty
                        ? 'Welcome back'
                        : 'Hi, ${user.name.split(' ').first}',
                    style: textTheme.headlineMedium,
                  ),
                  SyncStatusChip(
                    state: badgeState,
                    pendingCount: pending,
                    onTap: () => unawaited(
                      ref.read(syncControllerProvider.notifier).syncNow(),
                    ),
                  ),
                ],
              ),
              SizedBox(height: spacing.lg),
              coursesAsync.when(
                loading: () => const StateSkeletonList(itemCount: 2),
                error: (err, _) => StateErrorView(
                  error: err,
                  onRetry: () => ref.invalidate(myCoursesProvider),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return StateEmptyView(
                      icon: Icons.school_outlined,
                      title: 'Start your first course',
                      message:
                          'Enroll in a course from Explore to resume it anytime — even offline.',
                      actionLabel: 'Browse courses',
                      onAction: () => context.go('/explore'),
                    );
                  }
                  final hero = items.firstWhere(
                    (i) => !i.isCompleted,
                    orElse: () => items.first,
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _ContinueHeroCard(item: hero),
                      SizedBox(height: spacing.xl),
                      Text('Your courses', style: textTheme.titleLarge),
                      SizedBox(height: spacing.md),
                      for (final item in items.take(4)) ...<Widget>[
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

class _ContinueHeroCard extends StatelessWidget {
  const _ContinueHeroCard({required this.item});

  final EnrolledCourseItem item;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: EdgeInsets.all(spacing.lg),
      decoration: ShapeDecoration(
        color: colors.primarySoft,
        shape: shapes.cardShape(side: BorderSide(color: colors.primary)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'CONTINUE LEARNING',
            style: textTheme.labelSmall?.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: spacing.sm),
          Text(item.course.title, style: textTheme.titleLarge),
          if (item.lastLessonTitle != null) ...<Widget>[
            SizedBox(height: spacing.xs),
            Text(
              'Next: ${item.lastLessonTitle}',
              style: textTheme.bodyMedium?.copyWith(color: colors.inkSecondary),
            ),
          ],
          SizedBox(height: spacing.md),
          ElevatedButton.icon(
            onPressed: () {
              if (item.lastLessonId != null) {
                unawaited(
                  context.push('/lesson/${item.course.id}/${item.lastLessonId}'),
                );
              } else {
                unawaited(context.push('/course/${item.course.id}'));
              }
            },
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text('Resume (${item.percent}%)'),
          ),
        ],
      ),
    );
  }
}
