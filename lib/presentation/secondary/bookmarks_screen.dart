import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/errors/error_mapper.dart';
import '../../core/errors/result.dart';
import '../../data/models/learning_dto.dart';
import '../../data/models/sync_enums.dart';
import '../../domain/entities/course.dart';
import '../shared/course_card.dart';
import '../shared/state_views.dart';
import '../shared/study_top_bar.dart';
import '../state/app_providers.dart';
import '../state/courses_notifier.dart';
import '../state/preferences_notifier.dart';

/// Offline-first list of bookmarked courses with instant Undo on removal.
class BookmarksScreen extends ConsumerStatefulWidget {
  const BookmarksScreen({super.key});

  @override
  ConsumerState<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends ConsumerState<BookmarksScreen> {
  List<CourseEntity> _items = const <CourseEntity>[];
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = _items.isEmpty;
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
      final courses = courseRows
          .map(LearningDto.parseCourse)
          .where((c) => bookmarkedIds.contains(c.id))
          .map((c) => c.copyWith(isBookmarked: true))
          .toList(growable: false)
        ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      if (!mounted) return;
      setState(() {
        _items = courses;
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

  Future<void> _removeBookmark(CourseEntity course) async {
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
      _items = _items.where((c) => c.id != course.id).toList(growable: false);
    });
    ref.invalidate(catalogProvider);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Removed "${course.title}" from bookmarks'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => _restoreBookmark(course, messenger),
        ),
      ),
    );
  }

  Future<void> _restoreBookmark(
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

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);

    return Scaffold(
      backgroundColor: colors.canvas,
      appBar: StudyTopBar(
        title: 'Bookmarks',
        subtitle: _loading || _error != null
            ? null
            : '${_items.length} saved offline',
      ),
      body: SafeArea(
        top: false,
        child: _BookmarksBody(
          loading: _loading,
          error: _error,
          items: _items,
          spacing: spacing,
          onRetry: _load,
          onRefresh: _load,
          onExplore: () => context.go('/explore'),
          onOpenCourse: (id) => context.push('/course/$id'),
          onToggleBookmark: _removeBookmark,
        ),
      ),
    );
  }
}

class _BookmarksBody extends StatelessWidget {
  const _BookmarksBody({
    required this.loading,
    required this.error,
    required this.items,
    required this.spacing,
    required this.onRetry,
    required this.onRefresh,
    required this.onExplore,
    required this.onOpenCourse,
    required this.onToggleBookmark,
  });

  final bool loading;
  final Object? error;
  final List<CourseEntity> items;
  final AppSpacing spacing;
  final VoidCallback onRetry;
  final Future<void> Function() onRefresh;
  final VoidCallback onExplore;
  final ValueChanged<String> onOpenCourse;
  final ValueChanged<CourseEntity> onToggleBookmark;

  @override
  Widget build(BuildContext context) {
    if (loading) return const StateSkeletonList(itemCount: 3);
    if (error != null) return StateErrorView(error: error!, onRetry: onRetry);
    if (items.isEmpty) {
      return StateEmptyView(
        icon: Icons.bookmark_border_rounded,
        title: 'No saved courses yet',
        message: 'Bookmark courses from Explore to keep them handy offline.',
        actionLabel: 'Explore courses',
        onAction: onExplore,
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: RefreshIndicator(
          onRefresh: onRefresh,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.all(spacing.lg),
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
        ),
      ),
    );
  }
}
