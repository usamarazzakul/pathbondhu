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
import '../state/auth_notifier.dart';
import '../state/courses_notifier.dart';
import '../state/preferences_notifier.dart';
import 'home_discovery_sections.dart';

/// Minimalist Quiet Study Notebook home screen with instant-open hero resume.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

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
    final s = ref.watch(stringsProvider);
    final coursesAsync = ref.watch(myCoursesProvider);
    final catalogAsync = ref.watch(catalogProvider);
    final spacing = AppSpacing.of(context);
    final textTheme = Theme.of(context).textTheme;

    final headerSliver = SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.fromLTRB(spacing.lg, spacing.md, spacing.lg, spacing.lg),
        child: _HomeHeader(
          initials: _initials(user?.name),
          firstName: _firstName(user?.name),
          onAvatarTap: () {
            fireHaptic(context, ref, (h) => h.select);
            context.go('/profile');
          },
          onNotificationsTap: () {
            fireHaptic(context, ref, (h) => h.select);
            unawaited(context.push('/notifications'));
          },
        ),
      ),
    );

    return RefreshIndicator(
      onRefresh: () => ref.read(myCoursesProvider.notifier).refresh(),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: <Widget>[
              headerSliver,
              ...coursesAsync.when(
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
                    final catalog = catalogAsync.value ?? const <CourseEntity>[];
                    final discovery = splitDiscovery(catalog);
                    return <Widget>[
                      SliverPadding(
                        padding: EdgeInsets.symmetric(horizontal: spacing.lg),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              _NewLearnerHeroCard(
                                strings: s,
                                onExplore: () {
                                  fireHaptic(context, ref, (h) => h.select);
                                  context.go('/explore');
                                },
                              ),
                              SizedBox(height: spacing.md),
                              const _QuickLinksStrip(),
                              SizedBox(height: spacing.lg),
                            ],
                          ),
                        ),
                      ),
                      if (catalogAsync.isLoading && catalog.isEmpty)
                        const SliverToBoxAdapter(
                          child: StateSkeletonList(itemCount: 2),
                        )
                      else if (catalog.isEmpty)
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            spacing.lg,
                            0,
                            spacing.lg,
                            spacing.dockBottomClearance,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: StateEmptyView(
                              icon: Icons.explore_outlined,
                              title: s.catalogOfflineTitle,
                              message: s.catalogOfflineMsg,
                              actionLabel: s.retry,
                              onAction: () => ref.invalidate(catalogProvider),
                            ),
                          ),
                        )
                      else ...<Widget>[
                        SliverToBoxAdapter(
                          child: FeaturedCoursesRail(
                            courses: discovery.featured,
                            onSeeAll: () {
                              fireHaptic(context, ref, (h) => h.select);
                              context.go('/explore');
                            },
                            onToggleBookmark: (id) =>
                                unawaited(_toggleBookmark(context, ref, id)),
                          ),
                        ),
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            spacing.lg,
                            spacing.xl,
                            spacing.lg,
                            spacing.sm,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    s.popularCourses,
                                    style: textTheme.titleLarge,
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    fireHaptic(context, ref, (h) => h.select);
                                    context.go('/explore');
                                  },
                                  child: Text(s.seeAll),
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
                            itemCount: discovery.popular.length,
                            separatorBuilder: (_, _) =>
                                SizedBox(height: spacing.md),
                            itemBuilder: (context, index) {
                              final course = discovery.popular[index];
                              return CourseSummaryCard(
                                course: course,
                                onTap: () => unawaited(
                                  context.push('/course/${course.id}'),
                                ),
                                onToggleBookmark: () => unawaited(
                                  _toggleBookmark(context, ref, course.id),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ];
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
                  final previewItems = items.take(4).toList(growable: false);
                  final enrolledIds = items.map((i) => i.course.id).toSet();
                  final discovery = splitDiscovery(
                    catalogAsync.value ?? const <CourseEntity>[],
                    excludeIds: enrolledIds,
                  );

                  return <Widget>[
                    SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: spacing.lg),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            _ContinueHeroCard(
                              strings: s,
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
                                  unawaited(
                                    context.push('/course/${hero.course.id}'),
                                  );
                                }
                              },
                            ),
                            SizedBox(height: spacing.lg),
                            _StudyStatsLine(
                              strings: s,
                              enrolledCount: items.length,
                              completedCount: completedCount,
                              onTap: () {
                                fireHaptic(context, ref, (h) => h.select);
                                context.go('/courses');
                              },
                            ),
                            SizedBox(height: spacing.sm),
                            const _QuickLinksStrip(),
                            SizedBox(height: spacing.xl),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    s.yourCourses,
                                    style: textTheme.titleLarge,
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    fireHaptic(context, ref, (h) => h.select);
                                    context.go('/courses');
                                  },
                                  child: Text(s.seeAll),
                                ),
                              ],
                            ),
                            SizedBox(height: spacing.sm),
                          ],
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        spacing.lg,
                        0,
                        spacing.lg,
                        discovery.featured.isEmpty
                            ? spacing.dockBottomClearance + spacing.md
                            : spacing.xl,
                      ),
                      sliver: SliverList.separated(
                        itemCount: previewItems.length,
                        separatorBuilder: (_, _) => SizedBox(height: spacing.md),
                        itemBuilder: (context, index) {
                          final item = previewItems[index];
                          return CourseSummaryCard(
                            course: item.course,
                            progressPercent: item.percent,
                            onTap: () =>
                                unawaited(context.push('/course/${item.course.id}')),
                            onToggleBookmark: () => unawaited(
                              _toggleBookmark(context, ref, item.course.id),
                            ),
                          );
                        },
                      ),
                    ),
                    if (discovery.featured.isNotEmpty) ...<Widget>[
                      SliverToBoxAdapter(
                        child: FeaturedCoursesRail(
                          courses: discovery.featured,
                          onSeeAll: () {
                            fireHaptic(context, ref, (h) => h.select);
                            context.go('/explore');
                          },
                          onToggleBookmark: (id) =>
                              unawaited(_toggleBookmark(context, ref, id)),
                        ),
                      ),
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          spacing.lg,
                          spacing.xl,
                          spacing.lg,
                          spacing.sm,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  'Popular courses',
                                  style: textTheme.titleLarge,
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  fireHaptic(context, ref, (h) => h.select);
                                  context.go('/explore');
                                },
                                child: const Text('See all'),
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
                          itemCount: discovery.popular.length,
                          separatorBuilder: (_, _) =>
                              SizedBox(height: spacing.md),
                          itemBuilder: (context, index) {
                            final course = discovery.popular[index];
                            return CourseSummaryCard(
                              course: course,
                              onTap: () => unawaited(
                                context.push('/course/${course.id}'),
                              ),
                              onToggleBookmark: () => unawaited(
                                _toggleBookmark(context, ref, course.id),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ];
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
    required this.firstName,
    required this.onAvatarTap,
    required this.onNotificationsTap,
  });

  final String initials;
  final String firstName;
  final VoidCallback onAvatarTap;
  final VoidCallback onNotificationsTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: <Widget>[
        Semantics(
          button: true,
          label: 'Open profile',
          child: Material(
            color: colors.primarySoft,
            shape: shapes.pillShape(),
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
        Expanded(
          child: Text(firstName, style: textTheme.headlineMedium),
        ),
        StudyCircleIconButton(
          icon: Icons.notifications_none_rounded,
          tooltip: 'Notifications',
          onPressed: onNotificationsTap,
        ),
      ],
    );
  }
}

class _ContinueHeroCard extends StatelessWidget {
  const _ContinueHeroCard({
    required this.strings,
    required this.item,
    required this.onResume,
  });

  final AppStrings strings;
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

    final mm = (item.lastPositionSeconds ~/ 60).toString().padLeft(2, '0');
    final ss = (item.lastPositionSeconds % 60).toString().padLeft(2, '0');

    return ClipRRect(
      borderRadius: shapes.heroRadius,
      child: Container(
        color: colors.heroSurface,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: ExcludeSemantics(
                child: CustomPaint(
                  painter: _HeroContourPainter(color: colors.onHeroMuted),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(spacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: spacing.sm + 2,
                                vertical: spacing.xs / 2 + 1,
                              ),
                              decoration: ShapeDecoration(
                                color: colors.onHero.withValues(alpha: 0.12),
                                shape: shapes.pillShape(),
                              ),
                              child: Text(
                                item.course.category,
                                style: textTheme.labelSmall?.copyWith(
                                  color: colors.onHero,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            SizedBox(height: spacing.sm),
                            Text(
                              item.course.title,
                              style: textTheme.headlineMedium?.copyWith(
                                color: colors.onHero,
                              ),
                            ),
                            SizedBox(height: spacing.xs),
                            Text(
                              item.lastLessonTitle != null
                                  ? strings.upNext(item.lastLessonTitle!)
                                  : strings.completedOfTotal(
                                      item.completedLessons,
                                      total,
                                    ),
                              style: textTheme.bodyMedium?.copyWith(
                                color: colors.onHeroMuted,
                                fontFeatures: AppTypography.tabularFigures,
                              ),
                            ),
                            SizedBox(height: spacing.xs / 2),
                            Text(
                              strings.completedOfTotal(
                                item.completedLessons,
                                total,
                              ),
                              style: textTheme.labelSmall?.copyWith(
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
                        size: 76,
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
                          ? strings.reviewCourse
                          : (item.lastPositionSeconds > 0
                                ? strings.resumeAt('$mm:$ss')
                                : strings.resumeLesson),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Welcoming hero shown when the student has no enrolled courses yet.
class _NewLearnerHeroCard extends StatelessWidget {
  const _NewLearnerHeroCard({required this.strings, required this.onExplore});

  final AppStrings strings;
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    return ClipRRect(
      borderRadius: shapes.heroRadius,
      child: Container(
        color: colors.heroSurface,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: ExcludeSemantics(
                child: CustomPaint(
                  painter: _HeroContourPainter(color: colors.onHeroMuted),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(spacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    strings.readyToStart,
                    style: textTheme.labelMedium?.copyWith(
                      color: colors.onHeroMuted,
                    ),
                  ),
                  SizedBox(height: spacing.xs),
                  Text(
                    strings.pickFirstCourse,
                    style: textTheme.headlineMedium?.copyWith(
                      color: colors.onHero,
                    ),
                  ),
                  SizedBox(height: spacing.xs),
                  Text(
                    strings.pickFirstSubtitle,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.onHeroMuted,
                    ),
                  ),
                  SizedBox(height: spacing.lg),
                  ElevatedButton.icon(
                    onPressed: onExplore,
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
                      child: Icon(Icons.explore_outlined),
                    ),
                    label: Text(strings.exploreCatalog),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Quiet architectural contour arcs giving the Home hero a signature texture.
class _HeroContourPainter extends CustomPainter {
  _HeroContourPainter({required Color color})
      : _paint = Paint()
          ..color = color.withValues(alpha: 0.08)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;

  final Paint _paint;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width - 28, size.height * 0.28);
    canvas.drawCircle(center, 72, _paint);
    canvas.drawCircle(center, 118, _paint);
    canvas.drawCircle(center, 168, _paint);
  }

  @override
  bool shouldRepaint(covariant _HeroContourPainter oldDelegate) =>
      oldDelegate._paint.color != _paint.color;
}

/// Hairline-ruled editorial stats strip replacing 3 boxy outline cards.
class _StudyStatsLine extends StatelessWidget {
  const _StudyStatsLine({
    required this.strings,
    required this.enrolledCount,
    required this.completedCount,
    required this.onTap,
  });

  final AppStrings strings;
  final int enrolledCount;
  final int completedCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final inProgress = (enrolledCount - completedCount).clamp(0, enrolledCount);

    return InkWell(
      onTap: onTap,
      borderRadius: AppShapes.of(context).controlRadius,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: spacing.sm),
        child: IntrinsicHeight(
          child: Row(
            children: <Widget>[
              Expanded(
                child: _InlineStat(value: '$enrolledCount', label: strings.enrolled),
              ),
              VerticalDivider(width: 1, color: colors.border),
              Expanded(
                child: _InlineStat(value: '$completedCount', label: strings.completed),
              ),
              VerticalDivider(width: 1, color: colors.border),
              Expanded(
                child: _InlineStat(value: '$inProgress', label: strings.inProgress),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InlineStat extends StatelessWidget {
  const _InlineStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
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
    );
  }
}

/// Fits cleanly on 360dp phones with zero horizontal clipping.
class _QuickLinksStrip extends ConsumerWidget {
  const _QuickLinksStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    final s = ref.watch(stringsProvider);
    final links = <({IconData icon, String label, String route})>[
      (icon: Icons.bookmark_outline_rounded, label: s.bookmarks, route: '/bookmarks'),
      (icon: Icons.edit_note_rounded, label: s.studyNotes, route: '/notes'),
    ];

    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colors.border),
          bottom: BorderSide(color: colors.border),
        ),
      ),
      child: Row(
        children: <Widget>[
          for (final link in links)
            Expanded(
              child: Semantics(
                button: true,
                label: link.label,
                child: InkWell(
                  onTap: () {
                    fireHaptic(context, ref, (h) => h.select);
                    unawaited(context.push(link.route));
                  },
                  customBorder: shapes.controlShape(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: spacing.touchTarget),
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: spacing.sm),
                      child: ExcludeSemantics(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(link.icon, size: 18, color: colors.primary),
                            SizedBox(width: spacing.xs),
                            Flexible(
                              child: Text(
                                link.label,
                                style: textTheme.labelMedium?.copyWith(
                                  color: colors.inkPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
