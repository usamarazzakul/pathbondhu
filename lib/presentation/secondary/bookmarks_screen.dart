import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/app_strings.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_motion.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../core/errors/error_mapper.dart';
import '../../core/errors/result.dart';
import '../../data/models/learning_dto.dart';
import '../../data/models/sync_enums.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/progress.dart';
import '../lessons/lesson_audio_card.dart';
import '../shared/course_card.dart';
import '../shared/state_views.dart';
import '../shared/study_top_bar.dart';
import '../state/app_providers.dart';
import '../state/courses_notifier.dart';
import '../state/preferences_notifier.dart';

/// Offline-first Bookmarks screen split into Courses and Video timestamps tabs.
class BookmarksScreen extends ConsumerStatefulWidget {
  const BookmarksScreen({super.key});

  @override
  ConsumerState<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends ConsumerState<BookmarksScreen> {
  int _tabIndex = 0;
  List<CourseEntity> _courses = const <CourseEntity>[];
  List<_VideoBookmarkItem> _videoBookmarks = const <_VideoBookmarkItem>[];
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = _courses.isEmpty && _videoBookmarks.isEmpty;
      _error = null;
    });
    try {
      final cache = ref.read(localCacheStoreProvider);
      final bookmarkRows = await cache.getAll(SyncEnums.entityBookmark);
      final bookmarkedIds = bookmarkRows
          .map((m) => m['courseId']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toSet();
      final courseRows = await cache.getAll(SyncEnums.entityCourse);
      final myCourseRows = await cache.getAll('my_course');
      final lessonRows = await cache.getAll(SyncEnums.entityLesson);
      final noteRows = await cache.getAll(SyncEnums.entityNote);

      final coursesById = <String, CourseEntity>{
        for (final c in courseRows.map(LearningDto.parseCourse)) c.id: c,
        for (final r in myCourseRows)
          if (LearningDto.asMap(r['course']) case final m when m.isNotEmpty)
            LearningDto.parseCourse(m).id: LearningDto.parseCourse(m),
      };
      final lessonsById = <String, LessonEntity>{
        for (final l in lessonRows.map(LearningDto.parseLesson)) l.id: l,
      };

      final courses = courseRows
          .map(LearningDto.parseCourse)
          .where((c) => bookmarkedIds.contains(c.id))
          .map((c) => c.copyWith(isBookmarked: true))
          .toList(growable: false)
        ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));

      final videoBookmarks = <_VideoBookmarkItem>[];
      for (final row in noteRows) {
        final note = LearningDto.parseNote(row);
        if (!note.isVideoBookmark) continue;
        final lesson = lessonsById[note.lessonId];
        final course = lesson == null ? null : coursesById[lesson.courseId];
        videoBookmarks.add(
          _VideoBookmarkItem(note: note, lesson: lesson, course: course),
        );
      }
      videoBookmarks.sort((a, b) => b.note.updatedAt.compareTo(a.note.updatedAt));

      if (!mounted) return;
      setState(() {
        _courses = courses;
        _videoBookmarks = videoBookmarks;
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

  void _selectTab(int index) {
    if (_tabIndex == index) return;
    fireHaptic(context, ref, (h) => h.select);
    setState(() => _tabIndex = index);
  }

  Future<void> _removeCourseBookmark(CourseEntity course) async {
    final messenger = ScaffoldMessenger.of(context);
    fireHaptic(context, ref, (h) => h.select);
    final res = await ref
        .read(learningRepositoryProvider)
        .toggleBookmark(course.id);
    if (!mounted) return;
    if (res case Err<bool>(:final failure)) {
      messenger.showSnackBar(SnackBar(content: Text(failure.message)));
      return;
    }
    setState(() {
      _courses = _courses.where((c) => c.id != course.id).toList(growable: false);
    });
    ref.invalidate(catalogProvider);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Removed "${course.title}" from bookmarks'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => _restoreCourseBookmark(course, messenger),
        ),
      ),
    );
  }

  Future<void> _restoreCourseBookmark(
    CourseEntity course,
    ScaffoldMessengerState messenger,
  ) async {
    final res = await ref
        .read(learningRepositoryProvider)
        .toggleBookmark(course.id);
    if (res case Err<bool>(:final failure)) {
      messenger.showSnackBar(SnackBar(content: Text(failure.message)));
      return;
    }
    if (!mounted) return;
    ref.invalidate(catalogProvider);
    await _load();
  }

  Future<void> _removeVideoBookmark(_VideoBookmarkItem item) async {
    final messenger = ScaffoldMessenger.of(context);
    fireHaptic(context, ref, (h) => h.select);
    final res = await ref
        .read(learningRepositoryProvider)
        .deleteNote(item.note.id);
    if (!mounted) return;
    if (res case Err<void>(:final failure)) {
      messenger.showSnackBar(SnackBar(content: Text(failure.message)));
      return;
    }
    setState(() {
      _videoBookmarks = _videoBookmarks
          .where((v) => v.note.id != item.note.id)
          .toList(growable: false);
    });
    final stamp = formatMediaSeconds(item.note.atSeconds ?? 0);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Removed bookmark at $stamp'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => _restoreVideoBookmark(item.note, messenger),
        ),
      ),
    );
  }

  Future<void> _restoreVideoBookmark(
    NoteEntity note,
    ScaffoldMessengerState messenger,
  ) async {
    final res = await ref
        .read(learningRepositoryProvider)
        .saveNote(
          lessonId: note.lessonId,
          body: note.body,
          atSeconds: note.atSeconds,
        );
    if (res case Err<NoteEntity>(:final failure)) {
      messenger.showSnackBar(SnackBar(content: Text(failure.message)));
      return;
    }
    if (!mounted) return;
    await _load();
  }

  void _openVideoBookmark(_VideoBookmarkItem item) {
    final lesson = item.lesson;
    if (lesson == null || lesson.courseId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sync this course online to open the linked lesson.'),
        ),
      );
      return;
    }
    fireHaptic(context, ref, (h) => h.select);
    final at = item.note.atSeconds ?? 0;
    unawaited(
      context.push('/lesson/${lesson.courseId}/${lesson.id}?at=$at'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final total = _courses.length + _videoBookmarks.length;

    return Scaffold(
      backgroundColor: colors.canvas,
      appBar: StudyTopBar(
        title: s.bookmarks,
        subtitle: _loading || _error != null ? null : '$total ${s.saved}',
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: <Widget>[
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    spacing.lg,
                    spacing.sm,
                    spacing.lg,
                    spacing.md,
                  ),
                  child: _BookmarksTabBar(
                    strings: s,
                    selectedIndex: _tabIndex,
                    courseCount: _courses.length,
                    videoCount: _videoBookmarks.length,
                    onSelect: _selectTab,
                  ),
                ),
                Expanded(
                  child: _loading
                      ? const StateSkeletonList(itemCount: 3)
                      : _error != null
                          ? StateErrorView(error: _error!, onRetry: _load)
                          : _tabIndex == 0
                              ? _CoursesTabBody(
                                  items: _courses,
                                  onRefresh: _load,
                                  onExplore: () => context.go('/explore'),
                                  onOpenCourse: (id) =>
                                      unawaited(context.push('/course/$id')),
                                  onToggleBookmark: _removeCourseBookmark,
                                )
                              : _VideosTabBody(
                                  items: _videoBookmarks,
                                  onRefresh: _load,
                                  onOpenCourses: () => context.go('/courses'),
                                  onOpenBookmark: _openVideoBookmark,
                                  onDeleteBookmark: _removeVideoBookmark,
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

final class _VideoBookmarkItem {
  const _VideoBookmarkItem({
    required this.note,
    required this.lesson,
    required this.course,
  });

  final NoteEntity note;
  final LessonEntity? lesson;
  final CourseEntity? course;
}

class _BookmarksTabBar extends StatelessWidget {
  const _BookmarksTabBar({
    required this.strings,
    required this.selectedIndex,
    required this.courseCount,
    required this.videoCount,
    required this.onSelect,
  });

  final AppStrings strings;
  final int selectedIndex;
  final int courseCount;
  final int videoCount;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final motion = AppMotion.of(context);
    final textTheme = Theme.of(context).textTheme;
    final tabs = <({String label, int count})>[
      (label: strings.coursesTab, count: courseCount),
      (label: strings.videosTab, count: videoCount),
    ];

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: colors.surfaceMuted,
        shape: shapes.pillShape(),
      ),
      child: Padding(
        padding: EdgeInsets.all(spacing.xs),
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: AnimatedAlign(
                duration: AppMotion.resolve(context, motion.normal),
                curve: motion.enterCurve,
                alignment: selectedIndex == 0
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  heightFactor: 1.0,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: colors.surface,
                      shape: shapes.pillShape(),
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: <Widget>[
                for (var i = 0; i < tabs.length; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: selectedIndex == i,
                      label: '${tabs[i].label}, ${tabs[i].count} saved',
                      child: InkWell(
                        onTap: () => onSelect(i),
                        customBorder: shapes.pillShape(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: spacing.touchTarget,
                          ),
                          child: Center(
                            child: ExcludeSemantics(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(
                                    tabs[i].label,
                                    style: textTheme.labelLarge?.copyWith(
                                      color: selectedIndex == i
                                          ? colors.inkPrimary
                                          : colors.inkSecondary,
                                      fontWeight: selectedIndex == i
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                  SizedBox(width: spacing.xs + 2),
                                  Text(
                                    '${tabs[i].count}',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: selectedIndex == i
                                          ? colors.primary
                                          : colors.inkSecondary,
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
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CoursesTabBody extends StatelessWidget {
  const _CoursesTabBody({
    required this.items,
    required this.onRefresh,
    required this.onExplore,
    required this.onOpenCourse,
    required this.onToggleBookmark,
  });

  final List<CourseEntity> items;
  final Future<void> Function() onRefresh;
  final VoidCallback onExplore;
  final ValueChanged<String> onOpenCourse;
  final ValueChanged<CourseEntity> onToggleBookmark;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    if (items.isEmpty) {
      return StateEmptyView(
        icon: Icons.bookmark_border_rounded,
        title: 'No saved courses yet',
        message: 'Bookmark courses from Explore to keep them handy offline.',
        actionLabel: 'Explore courses',
        onAction: onExplore,
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          spacing.lg,
          0,
          spacing.lg,
          spacing.xxl,
        ),
        itemCount: items.length,
        separatorBuilder: (_, _) => SizedBox(height: spacing.md),
        itemBuilder: (_, index) {
          final course = items[index];
          return CourseSummaryCard(
            course: course,
            onTap: () => onOpenCourse(course.id),
            onToggleBookmark: () => onToggleBookmark(course),
          );
        },
      ),
    );
  }
}

class _VideosTabBody extends StatelessWidget {
  const _VideosTabBody({
    required this.items,
    required this.onRefresh,
    required this.onOpenCourses,
    required this.onOpenBookmark,
    required this.onDeleteBookmark,
  });

  final List<_VideoBookmarkItem> items;
  final Future<void> Function() onRefresh;
  final VoidCallback onOpenCourses;
  final ValueChanged<_VideoBookmarkItem> onOpenBookmark;
  final ValueChanged<_VideoBookmarkItem> onDeleteBookmark;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    if (items.isEmpty) {
      return StateEmptyView(
        icon: Icons.video_library_outlined,
        title: 'No video bookmarks yet',
        message:
            'Tap the bookmark icon while watching a video to save a timestamp.',
        actionLabel: 'My courses',
        onAction: onOpenCourses,
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          spacing.lg,
          0,
          spacing.lg,
          spacing.xxl,
        ),
        itemCount: items.length,
        separatorBuilder: (_, _) => SizedBox(height: spacing.md),
        itemBuilder: (_, index) {
          final item = items[index];
          return _VideoBookmarkCard(
            item: item,
            onTap: () => onOpenBookmark(item),
            onDelete: () => onDeleteBookmark(item),
          );
        },
      ),
    );
  }
}

class _VideoBookmarkCard extends StatelessWidget {
  const _VideoBookmarkCard({
    required this.item,
    required this.onTap,
    required this.onDelete,
  });

  final _VideoBookmarkItem item;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;
    final stamp = formatMediaSeconds(item.note.atSeconds ?? 0);
    final lessonTitle = item.lesson?.title ?? 'Saved lesson';
    final courseTitle = item.course?.title;

    return Semantics(
      button: true,
      label: 'Jump to $stamp in $lessonTitle: ${item.note.body}',
      child: Material(
        color: colors.surface,
        shape: shapes.cardShape(),
        child: InkWell(
          onTap: onTap,
          customBorder: shapes.cardShape(),
          child: ClipRRect(
            borderRadius: shapes.cardRadius,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  ColoredBox(
                    color: colors.accent,
                    child: const SizedBox(width: 4),
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.all(spacing.md),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: spacing.sm + 2,
                              vertical: spacing.xs + 2,
                            ),
                            decoration: ShapeDecoration(
                              color: colors.accentSoft,
                              shape: shapes.pillShape(),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                ExcludeSemantics(
                                  child: Icon(
                                    Icons.play_arrow_rounded,
                                    size: 15,
                                    color: colors.accent,
                                  ),
                                ),
                                Text(
                                  stamp,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: colors.accent,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: AppTypography.tabularFigures,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: spacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                Text(lessonTitle, style: textTheme.titleSmall),
                                if (courseTitle != null &&
                                    courseTitle.isNotEmpty) ...<Widget>[
                                  SizedBox(height: spacing.xs / 2),
                                  Text(
                                    courseTitle,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colors.inkSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Remove bookmark at $stamp',
                            constraints: BoxConstraints(
                              minWidth: spacing.touchTarget,
                              minHeight: spacing.touchTarget,
                            ),
                            onPressed: onDelete,
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 20,
                              color: colors.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
