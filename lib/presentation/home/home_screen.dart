import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../core/clock_provider.dart';
import '../../core/errors/result.dart';
import '../../core/network/connectivity_service.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/progress.dart';
import '../shared/course_card.dart';
import '../shared/progress_ring.dart';
import '../shared/state_views.dart';
import '../shared/study_top_bar.dart';
import '../shared/sync_status_chip.dart';
import '../state/app_providers.dart';
import '../state/auth_notifier.dart';
import '../state/courses_notifier.dart';
import '../state/preferences_notifier.dart';

/// Instant-open Daylight Study home dashboard with Continue Learning hero.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greetingForHour(int hour) => switch (hour) {
    >= 5 && < 12 => 'Good morning',
    >= 12 && < 17 => 'Good afternoon',
    >= 17 && < 21 => 'Good evening',
    _ => 'Welcome back',
  };

  String _firstName(String? rawName) {
    final trimmed = rawName?.trim() ?? '';
    if (trimmed.isEmpty) return 'Learner';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  String _initials(String? rawName) {
    final trimmed = rawName?.trim() ?? '';
    if (trimmed.isEmpty) return 'PB';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Future<void> _toggleBookmark(
    BuildContext context,
    WidgetRef ref,
    String courseId,
  ) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    fireHaptic(context, ref, (h) => h.commit);
    final res = await ref
        .read(learningRepositoryProvider)
        .toggleBookmark(courseId);
    if (!context.mounted) return;
    switch (res) {
      case Ok<bool>():
        ref.invalidate(myCoursesProvider);
        ref.invalidate(catalogProvider);
      case Err<bool>(:final failure):
        messenger?.showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider.select((s) => s.value));
    final pending = ref.watch(pendingSyncCountProvider).value ?? 0;
    final online = ref.watch(isOnlineProvider).value ?? true;
    final coursesAsync = ref.watch(myCoursesProvider);
    final hour = ref.watch(clockProvider).now().hour;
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
            padding: EdgeInsets.fromLTRB(
              spacing.lg,
              spacing.lg,
              spacing.lg,
              spacing.dockBottomClearance,
            ),
            children: <Widget>[
              _HomeHeader(
                initials: _initials(user?.name),
                greeting: _greetingForHour(hour),
                firstName: _firstName(user?.name),
                badgeState: badgeState,
                pendingCount: pending,
                onAvatarTap: () {
                  fireHaptic(context, ref, (h) => h.select);
                  context.go('/profile');
                },
                onSyncTap: () {
                  fireHaptic(context, ref, (h) => h.select);
                  unawaited(
                    ref.read(syncControllerProvider.notifier).syncNow(),
                  );
                },
                onNotificationsTap: () {
                  fireHaptic(context, ref, (h) => h.select);
                  unawaited(context.push('/notifications'));
                },
              ),
              SizedBox(height: spacing.lg),
              coursesAsync.when(
                loading: () => const StateSkeletonList(itemCount: 3),
                error: (err, _) => StateErrorView(
                  error: err,
                  onRetry: () => ref.invalidate(myCoursesProvider),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        const _QuickAccessRow(),
                        SizedBox(height: spacing.lg),
                        StateEmptyView(
                          icon: Icons.school_outlined,
                          title: 'Start your first course',
                          message:
                              'Enroll in a course from Explore to resume it anytime — even offline.',
                          actionLabel: 'Browse courses',
                          onAction: () => context.go('/explore'),
                        ),
                      ],
                    );
                  }
                  final hero = items.firstWhere(
                    (i) => !i.isCompleted && i.lastPositionSeconds > 0,
                    orElse: () => items.firstWhere(
                      (i) => !i.isCompleted,
                      orElse: () => items.first,
                    ),
                  );
                  final completedCount =
                      items.where((i) => i.isCompleted).length;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _ContinueHeroCard(
                        item: hero,
                        onResume: () {
                          fireHaptic(context, ref, (h) => h.select);
                          if (hero.lastLessonId != null) {
                            unawaited(
                              context.push(
                                '/lesson/${hero.course.id}/${hero.lastLessonId}',
                              ),
                            );
                          } else {
                            unawaited(context.push('/course/${hero.course.id}'));
                          }
                        },
                      ),
                      SizedBox(height: spacing.md),
                      _StudySnapshotStrip(
                        enrolledCount: items.length,
                        completedCount: completedCount,
                        pendingSyncCount: pending,
                        onEnrolledTap: () {
                          fireHaptic(context, ref, (h) => h.select);
                          context.go('/courses');
                        },
                        onPendingTap: () {
                          fireHaptic(context, ref, (h) => h.select);
                          unawaited(context.push('/sync-diagnostics'));
                        },
                      ),
                      SizedBox(height: spacing.md),
                      const _QuickAccessRow(),
                      SizedBox(height: spacing.xl),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              'Your courses',
                              style: textTheme.titleLarge,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              fireHaptic(context, ref, (h) => h.select);
                              context.go('/courses');
                            },
                            child: const Text('See all'),
                          ),
                        ],
                      ),
                      SizedBox(height: spacing.sm),
                      for (final item in items.take(4)) ...<Widget>[
                        CourseSummaryCard(
                          course: item.course,
                          progressPercent: item.percent,
                          hasPendingSync: item.hasPendingSync,
                          onTap: () => context.push('/course/${item.course.id}'),
                          onToggleBookmark: () => unawaited(
                            _toggleBookmark(context, ref, item.course.id),
                          ),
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

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.initials,
    required this.greeting,
    required this.firstName,
    required this.badgeState,
    required this.pendingCount,
    required this.onAvatarTap,
    required this.onSyncTap,
    required this.onNotificationsTap,
  });

  final String initials;
  final String greeting;
  final String firstName;
  final SyncBadgeState badgeState;
  final int pendingCount;
  final VoidCallback onAvatarTap;
  final VoidCallback onSyncTap;
  final VoidCallback onNotificationsTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: spacing.sm,
      runSpacing: spacing.sm,
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Semantics(
              button: true,
              label: 'Open profile',
              child: Material(
                color: colors.primarySoft,
                shape: shapes.pillShape(
                  side: BorderSide(color: colors.primary),
                ),
                child: InkWell(
                  onTap: onAvatarTap,
                  customBorder: shapes.pillShape(),
                  child: SizedBox(
                    width: spacing.touchTarget,
                    height: spacing.touchTarget,
                    child: Center(
                      child: ExcludeSemantics(
                        child: Text(
                          initials,
                          style: textTheme.labelLarge?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: spacing.md),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    greeting,
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.inkSecondary,
                    ),
                  ),
                  Text(firstName, style: textTheme.headlineMedium),
                ],
              ),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (badgeState != SyncBadgeState.synced) ...<Widget>[
              SyncStatusChip(
                state: badgeState,
                pendingCount: pendingCount,
                onTap: onSyncTap,
              ),
              SizedBox(width: spacing.sm),
            ],
            StudyCircleIconButton(
              icon: Icons.notifications_none_rounded,
              tooltip: 'Notifications',
              onPressed: onNotificationsTap,
            ),
          ],
        ),
      ],
    );
  }
}

class _ContinueHeroCard extends StatelessWidget {
  const _ContinueHeroCard({required this.item, required this.onResume});

  final EnrolledCourseItem item;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;
    final total = item.totalLessons > 0
        ? item.totalLessons
        : item.course.lessonCount;

    return Container(
      padding: EdgeInsets.all(spacing.lg),
      decoration: ShapeDecoration(
        color: colors.heroSurface,
        shape: shapes.heroShape(
          side: BorderSide(color: colors.onHeroMuted.withValues(alpha: 0.2)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: spacing.sm,
            runSpacing: spacing.xs,
            children: <Widget>[
              Text(
                'Continue learning',
                style: textTheme.labelMedium?.copyWith(
                  color: colors.onHeroMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (item.hasPendingSync)
                const SyncStatusChip(state: SyncBadgeState.pending),
            ],
          ),
          SizedBox(height: spacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      item.course.title,
                      style: textTheme.headlineMedium?.copyWith(
                        color: colors.onHero,
                      ),
                    ),
                    SizedBox(height: spacing.xs),
                    Text(
                      item.lastLessonTitle != null
                          ? 'Next: ${item.lastLessonTitle}'
                          : '${item.completedLessons} of $total lessons completed',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onHeroMuted,
                        fontFeatures: AppTypography.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: spacing.md),
              ProgressRing(
                percent: item.percent,
                size: 74,
                strokeWidth: 7,
                onDarkSurface: true,
              ),
            ],
          ),
          SizedBox(height: spacing.lg),
          ElevatedButton.icon(
            onPressed: onResume,
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.onHero,
              foregroundColor: colors.heroSurface,
              shape: shapes.pillShape(),
              elevation: 0,
              minimumSize: Size(0, spacing.touchTarget),
              padding: EdgeInsets.symmetric(
                horizontal: spacing.lg,
                vertical: spacing.md,
              ),
            ),
            icon: const ExcludeSemantics(
              child: Icon(Icons.play_arrow_rounded),
            ),
            label: Text(
              item.isCompleted
                  ? 'Review course'
                  : (item.lastPositionSeconds > 0
                        ? 'Resume at ${(item.lastPositionSeconds ~/ 60).toString().padLeft(2, '0')}:${(item.lastPositionSeconds % 60).toString().padLeft(2, '0')}'
                        : 'Resume lesson'),
            ),
          ),
        ],
      ),
    );
  }
}

class _StudySnapshotStrip extends StatelessWidget {
  const _StudySnapshotStrip({
    required this.enrolledCount,
    required this.completedCount,
    required this.pendingSyncCount,
    required this.onEnrolledTap,
    required this.onPendingTap,
  });

  final int enrolledCount;
  final int completedCount;
  final int pendingSyncCount;
  final VoidCallback onEnrolledTap;
  final VoidCallback onPendingTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final hasPending = pendingSyncCount > 0;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: _SnapshotTile(
              label: 'Enrolled',
              value: '$enrolledCount',
              icon: Icons.menu_book_outlined,
              accentColor: colors.primary,
              onTap: onEnrolledTap,
            ),
          ),
          SizedBox(width: spacing.sm),
          Expanded(
            child: _SnapshotTile(
              label: 'Completed',
              value: '$completedCount',
              icon: Icons.check_circle_outline_rounded,
              accentColor: colors.statusSynced,
            ),
          ),
          SizedBox(width: spacing.sm),
          Expanded(
            child: hasPending
                ? _SnapshotTile(
                    label: 'Waiting',
                    value: '$pendingSyncCount',
                    icon: Icons.cloud_upload_outlined,
                    accentColor: colors.statusPending,
                    borderColor: colors.statusPending,
                    onTap: onPendingTap,
                  )
                : _SnapshotTile(
                    label: 'In progress',
                    value: '${(enrolledCount - completedCount).clamp(0, enrolledCount)}',
                    icon: Icons.play_circle_outline_rounded,
                    accentColor: colors.primary,
                    onTap: onEnrolledTap,
                  ),
          ),
        ],
      ),
    );
  }
}

class _SnapshotTile extends StatelessWidget {
  const _SnapshotTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.accentColor,
    this.borderColor,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accentColor;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    final body = ExcludeSemantics(
      child: Padding(
        padding: EdgeInsets.all(spacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 18, color: accentColor),
            SizedBox(height: spacing.xs),
            Text(
              value,
              style: textTheme.headlineMedium?.copyWith(
                fontFeatures: AppTypography.tabularFigures,
              ),
            ),
            Text(
              label,
              style: textTheme.labelSmall?.copyWith(color: colors.inkSecondary),
            ),
          ],
        ),
      ),
    );

    return Semantics(
      button: onTap != null,
      label: '$label: $value',
      child: Material(
        color: colors.surface,
        shape: shapes.cardShape(
          side: BorderSide(color: borderColor ?? colors.border),
        ),
        child: onTap == null
            ? body
            : InkWell(
                onTap: onTap,
                customBorder: shapes.cardShape(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: spacing.touchTarget),
                  child: body,
                ),
              ),
      ),
    );
  }
}

class _QuickAccessRow extends ConsumerWidget {
  const _QuickAccessRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spacing = AppSpacing.of(context);
    final items = <({IconData icon, String label, String route})>[
      (
        icon: Icons.bookmark_outline_rounded,
        label: 'Bookmarks',
        route: '/bookmarks',
      ),
      (icon: Icons.edit_note_rounded, label: 'Study notes', route: '/notes'),
      (
        icon: Icons.sync_rounded,
        label: 'Sync status',
        route: '/sync-diagnostics',
      ),
      (
        icon: Icons.notifications_none_rounded,
        label: 'Notifications',
        route: '/notifications',
      ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          for (var i = 0; i < items.length; i++) ...<Widget>[
            _QuickAccessPill(
              icon: items[i].icon,
              label: items[i].label,
              onTap: () {
                fireHaptic(context, ref, (h) => h.select);
                unawaited(context.push(items[i].route));
              },
            ),
            if (i < items.length - 1) SizedBox(width: spacing.sm),
          ],
        ],
      ),
    );
  }
}

class _QuickAccessPill extends StatelessWidget {
  const _QuickAccessPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: colors.surface,
        shape: shapes.pillShape(side: BorderSide(color: colors.border)),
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
                    Icon(icon, size: 18, color: colors.primary),
                    SizedBox(width: spacing.xs + 2),
                    Text(
                      label,
                      style: textTheme.labelLarge?.copyWith(
                        color: colors.inkPrimary,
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
