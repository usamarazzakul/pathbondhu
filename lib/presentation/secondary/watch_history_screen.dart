import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/app_strings.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../core/clock_provider.dart';
import '../../core/errors/error_mapper.dart';
import '../../data/models/learning_dto.dart';
import '../../data/models/sync_enums.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/progress.dart';
import '../lessons/lesson_audio_card.dart';
import '../shared/state_views.dart';
import '../shared/study_top_bar.dart';
import '../state/app_providers.dart';
import '../state/preferences_notifier.dart';

/// Offline-first watch & study history grouped chronologically (Today/Yesterday/Earlier).
class WatchHistoryScreen extends ConsumerStatefulWidget {
  const WatchHistoryScreen({super.key});

  @override
  ConsumerState<WatchHistoryScreen> createState() => _WatchHistoryScreenState();
}

class _WatchHistoryScreenState extends ConsumerState<WatchHistoryScreen> {
  List<_HistoryEntry> _entries = const <_HistoryEntry>[];
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = _entries.isEmpty;
      _error = null;
    });
    try {
      final cache = ref.read(localCacheStoreProvider);
      final progressRows = await cache.getAll(SyncEnums.entityProgress);
      final lessonRows = await cache.getAll(SyncEnums.entityLesson);
      final courseRows = await cache.getAll(SyncEnums.entityCourse);
      final myCourseRows = await cache.getAll('my_course');

      final lessonsById = <String, LessonEntity>{
        for (final l in lessonRows.map(LearningDto.parseLesson)) l.id: l,
      };
      final coursesById = <String, CourseEntity>{
        for (final c in courseRows.map(LearningDto.parseCourse)) c.id: c,
        for (final r in myCourseRows)
          if (LearningDto.asMap(r['course']) case final m when m.isNotEmpty)
            LearningDto.parseCourse(m).id: LearningDto.parseCourse(m),
      };

      final items = <_HistoryEntry>[];
      for (final row in progressRows) {
        final progress = LearningDto.parseProgress(row);
        if (progress.positionSeconds <= 0 && !progress.isCompleted) continue;
        final lesson = lessonsById[progress.lessonId];
        if (lesson == null) continue;
        items.add(
          _HistoryEntry(
            progress: progress,
            lesson: lesson,
            course: coursesById[lesson.courseId],
          ),
        );
      }
      items.sort(
        (a, b) => b.progress.clientUpdatedAt.compareTo(a.progress.clientUpdatedAt),
      );

      if (!mounted) return;
      setState(() {
        _entries = items;
        _loading = false;
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ErrorMapper.fromException(e);
        _loading = false;
      });
    }
  }

  void _openEntry(_HistoryEntry entry) {
    fireHaptic(context, ref, (h) => h.select);
    final sec = entry.progress.positionSeconds;
    final dur = entry.lesson.durationSeconds ?? 0;
    final resume = !entry.progress.isCompleted && sec > 0 && (dur == 0 || sec < dur - 1);
    final query = resume ? '?at=$sec' : '';
    unawaited(
      context.push('/lesson/${entry.lesson.courseId}/${entry.lesson.id}$query'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final colors = AppColors.of(context);
    final now = ref.read(clockProvider).now().toLocal();

    return Scaffold(
      backgroundColor: colors.canvas,
      appBar: StudyTopBar(
        title: s.historyTitle,
        subtitle: _loading || _error != null || _entries.isEmpty
            ? null
            : '${_entries.length}',
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: _HistoryBody(
              strings: s,
              loading: _loading,
              error: _error,
              entries: _entries,
              now: now,
              onRefresh: _load,
              onExplore: () => context.go('/explore'),
              onTapEntry: _openEntry,
            ),
          ),
        ),
      ),
    );
  }
}

final class _HistoryEntry {
  const _HistoryEntry({
    required this.progress,
    required this.lesson,
    required this.course,
  });

  final LessonProgress progress;
  final LessonEntity lesson;
  final CourseEntity? course;
}

class _HistoryBody extends StatelessWidget {
  const _HistoryBody({
    required this.strings,
    required this.loading,
    required this.error,
    required this.entries,
    required this.now,
    required this.onRefresh,
    required this.onExplore,
    required this.onTapEntry,
  });

  final AppStrings strings;
  final bool loading;
  final Object? error;
  final List<_HistoryEntry> entries;
  final DateTime now;
  final Future<void> Function() onRefresh;
  final VoidCallback onExplore;
  final ValueChanged<_HistoryEntry> onTapEntry;

  String _bucketLabel(DateTime utcTime) {
    final local = utcTime.toLocal();
    final today = DateTime(now.year, now.month, now.day);
    final itemDay = DateTime(local.year, local.month, local.day);
    final diffDays = today.difference(itemDay).inDays;
    if (diffDays <= 0) return strings.today;
    if (diffDays == 1) return strings.yesterday;
    return strings.earlier;
  }

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colors = AppColors.of(context);

    if (loading) return const StateSkeletonList(itemCount: 4);
    if (error != null) return StateErrorView(error: error!, onRetry: onRefresh);
    if (entries.isEmpty) {
      return StateEmptyView(
        icon: Icons.history_rounded,
        title: 'No watch history yet',
        message: 'Lessons you watch, listen to, or complete will appear here.',
        actionLabel: 'Browse courses',
        onAction: onExplore,
      );
    }

    final rows = <Object>[];
    String? lastBucket;
    for (final entry in entries) {
      final bucket = _bucketLabel(entry.progress.clientUpdatedAt);
      if (bucket != lastBucket) {
        rows.add(bucket);
        lastBucket = bucket;
      }
      rows.add(entry);
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          spacing.lg,
          spacing.sm,
          spacing.lg,
          spacing.xxl,
        ),
        itemCount: rows.length,
        separatorBuilder: (_, index) =>
            SizedBox(height: rows[index] is String ? spacing.sm : spacing.md),
        itemBuilder: (context, index) {
          final item = rows[index];
          if (item is String) {
            return Padding(
              padding: EdgeInsets.only(top: index == 0 ? 0 : spacing.sm),
              child: Text(
                item,
                style: textTheme.titleSmall?.copyWith(color: colors.inkSecondary),
              ),
            );
          }
          final entry = item as _HistoryEntry;
          return _HistoryRowCard(
            entry: entry,
            now: now,
            onTap: () => onTapEntry(entry),
          );
        },
      ),
    );
  }
}

class _HistoryRowCard extends StatelessWidget {
  const _HistoryRowCard({
    required this.entry,
    required this.now,
    required this.onTap,
  });

  final _HistoryEntry entry;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    final lesson = entry.lesson;
    final progress = entry.progress;
    final courseTitle = entry.course?.title ?? 'Course';
    final category = entry.course?.category ?? '';
    final wash = category.isEmpty ? colors.primarySoft : colors.washForCategory(category);
    final icon = switch (lesson.type.toLowerCase()) {
      'audio' => Icons.headphones_rounded,
      'article' || 'text' => Icons.menu_book_outlined,
      _ => Icons.play_arrow_rounded,
    };

    final dur = lesson.durationSeconds ?? 0;
    final ratio = progress.isCompleted
        ? 1.0
        : (dur > 0 ? (progress.positionSeconds / dur).clamp(0.0, 1.0) : 0.0);
    final statusText = progress.isCompleted
        ? 'Completed'
        : (progress.positionSeconds > 0
              ? 'At ${formatMediaSeconds(progress.positionSeconds)}'
              : 'Started');
    final relTime = _relativeTime(progress.clientUpdatedAt.toLocal(), now);

    return Semantics(
      button: true,
      label: '${lesson.title} in $courseTitle, $statusText, $relTime',
      child: Material(
        color: colors.surface,
        shape: shapes.cardShape(),
        child: InkWell(
          onTap: onTap,
          customBorder: shapes.cardShape(),
          child: Padding(
            padding: EdgeInsets.all(spacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                // 16:9 mini-thumbnail with embedded progress micro-bar.
                ClipRRect(
                  borderRadius: shapes.controlRadius,
                  child: SizedBox(
                    width: 80,
                    height: 54,
                    child: Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        Positioned.fill(
                          child: ColoredBox(color: wash),
                        ),
                        ExcludeSemantics(
                          child: Icon(
                            icon,
                            size: 26,
                            color: progress.isCompleted
                                ? colors.statusSynced
                                : colors.primary,
                          ),
                        ),
                        if (ratio > 0)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 4,
                              backgroundColor: colors.border,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                progress.isCompleted
                                    ? colors.statusSynced
                                    : colors.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: spacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(lesson.title, style: textTheme.titleSmall),
                      SizedBox(height: spacing.xs / 2),
                      Text(
                        courseTitle,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.inkSecondary,
                        ),
                      ),
                      SizedBox(height: spacing.xs + 2),
                      Row(
                        children: <Widget>[
                          if (progress.isCompleted) ...<Widget>[
                            ExcludeSemantics(
                              child: Icon(
                                Icons.check_circle_rounded,
                                size: 13,
                                color: colors.statusSynced,
                              ),
                            ),
                            SizedBox(width: spacing.xs),
                          ],
                          Text(
                            statusText,
                            style: textTheme.labelSmall?.copyWith(
                              color: progress.isCompleted
                                  ? colors.statusSynced
                                  : colors.primary,
                              fontWeight: FontWeight.w700,
                              fontFeatures: AppTypography.tabularFigures,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            relTime,
                            style: textTheme.labelSmall?.copyWith(
                              color: colors.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(width: spacing.xs),
                ExcludeSemantics(
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: colors.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _relativeTime(DateTime then, DateTime now) {
  final diff = now.difference(then);
  if (diff.inSeconds < 60) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  const months = <String>[
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${then.day} ${months[then.month - 1]}';
}
