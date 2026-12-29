import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/app_strings.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../core/errors/error_mapper.dart';
import '../../core/storage/sync_queue/outbox_store.dart';
import '../../data/models/learning_dto.dart';
import '../../data/models/sync_enums.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/progress.dart';
import '../shared/state_views.dart';
import '../shared/study_top_bar.dart';
import '../state/app_providers.dart';

/// Offline-first hub listing all cached lesson notes with search and deep-links.
class NotesHubScreen extends ConsumerStatefulWidget {
  const NotesHubScreen({super.key});

  @override
  ConsumerState<NotesHubScreen> createState() => _NotesHubScreenState();
}

class _NotesHubScreenState extends ConsumerState<NotesHubScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<_NoteListItem> _allNotes = const <_NoteListItem>[];
  String _query = '';
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _allNotes.isEmpty;
      _error = null;
    });
    try {
      final cache = ref.read(localCacheStoreProvider);
      final outbox = ref.read(outboxStoreProvider);
      final noteRows = await cache.getAll(SyncEnums.entityNote);
      final lessonRows = await cache.getAll(SyncEnums.entityLesson);
      final due = await outbox.getDueMutations();
      final pendingIds = due.map((m) => m.entityId).toSet();
      final lessonsById = <String, LessonEntity>{
        for (final l in lessonRows.map(LearningDto.parseLesson)) l.id: l,
      };
      final items = noteRows
          .map(
            (row) => LearningDto.parseNote(
              row,
              isPendingSync: pendingIds.contains(row['id']?.toString()),
            ),
          )
          .where((n) => !n.isVideoBookmark)
          .map((n) => _NoteListItem(note: n, lesson: lessonsById[n.lessonId]))
          .toList(growable: false)
        ..sort((a, b) => b.note.updatedAt.compareTo(a.note.updatedAt));
      if (!mounted) return;
      setState(() {
        _allNotes = items;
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

  List<_NoteListItem> get _filtered {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _allNotes;
    return _allNotes.where((item) {
      final title = item.lesson?.title.toLowerCase() ?? '';
      return item.note.body.toLowerCase().contains(q) || title.contains(q);
    }).toList(growable: false);
  }

  void _openNote(_NoteListItem item) {
    final lesson = item.lesson;
    if (lesson == null || lesson.courseId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sync this course online to open the linked lesson.'),
        ),
      );
      return;
    }
    final at = item.note.atSeconds;
    final query = (at != null && at >= 0) ? '?at=$at' : '';
    unawaited(
      context.push('/lesson/${lesson.courseId}/${item.note.lessonId}$query'),
    );
  }

  void _clearSearch() {
    _searchCtrl.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final filtered = _filtered;

    return Scaffold(
      backgroundColor: colors.canvas,
      appBar: StudyTopBar(
        title: s.notesTitle,
        subtitle: _loading || _error != null
            ? null
            : '${_allNotes.length}',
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
                    spacing.md,
                    spacing.lg,
                    spacing.sm,
                  ),
                  child: _SearchPill(
                    hintText: s.searchNotesHint,
                    controller: _searchCtrl,
                    query: _query,
                    onChanged: (v) => setState(() => _query = v),
                    onClear: _clearSearch,
                  ),
                ),
                Expanded(
                  child: _NotesContent(
                    loading: _loading,
                    error: _error,
                    hasAnyNotes: _allNotes.isNotEmpty,
                    filtered: filtered,
                    onRetry: _load,
                    onRefresh: _load,
                    onClearSearch: _clearSearch,
                    onExplore: () => context.go('/explore'),
                    onOpenNote: _openNote,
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

final class _NoteListItem {
  const _NoteListItem({required this.note, this.lesson});
  final NoteEntity note;
  final LessonEntity? lesson;
}

class _SearchPill extends StatelessWidget {
  const _SearchPill({
    required this.hintText,
    required this.controller,
    required this.query,
    required this.onChanged,
    required this.onClear,
  });

  final String hintText;
  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: colors.surface,
        shape: shapes.pillShape(side: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: <Widget>[
          SizedBox(width: spacing.md),
          ExcludeSemantics(
            child: Icon(Icons.search_rounded, color: colors.inkSecondary),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: hintText,
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: spacing.sm,
                  vertical: spacing.md,
                ),
              ),
            ),
          ),
          if (query.isNotEmpty)
            Semantics(
              button: true,
              label: 'Clear search',
              child: IconButton(
                onPressed: onClear,
                constraints: BoxConstraints(
                  minWidth: spacing.touchTarget,
                  minHeight: spacing.touchTarget,
                ),
                icon: Icon(Icons.close_rounded, color: colors.inkSecondary),
              ),
            ),
        ],
      ),
    );
  }
}

class _NotesContent extends StatelessWidget {
  const _NotesContent({
    required this.loading,
    required this.error,
    required this.hasAnyNotes,
    required this.filtered,
    required this.onRetry,
    required this.onRefresh,
    required this.onClearSearch,
    required this.onExplore,
    required this.onOpenNote,
  });

  final bool loading;
  final Object? error;
  final bool hasAnyNotes;
  final List<_NoteListItem> filtered;
  final VoidCallback onRetry;
  final Future<void> Function() onRefresh;
  final VoidCallback onClearSearch;
  final VoidCallback onExplore;
  final ValueChanged<_NoteListItem> onOpenNote;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    if (loading) return const StateSkeletonList(itemCount: 4);
    if (error != null) return StateErrorView(error: error!, onRetry: onRetry);
    if (!hasAnyNotes) {
      return StateEmptyView(
        icon: Icons.edit_note_rounded,
        title: 'No study notes yet',
        message: 'Save notes inside any lesson to review them offline here.',
        actionLabel: 'Explore courses',
        onAction: onExplore,
      );
    }
    if (filtered.isEmpty) {
      return StateEmptyView(
        icon: Icons.search_off_rounded,
        title: 'No matching notes',
        message: 'Try another keyword or clear your search filter.',
        actionLabel: 'Clear search',
        onAction: onClearSearch,
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(spacing.lg),
        itemCount: filtered.length,
        separatorBuilder: (_, _) => SizedBox(height: spacing.md),
        itemBuilder: (_, index) => _NoteHubCard(
          item: filtered[index],
          onTap: () => onOpenNote(filtered[index]),
        ),
      ),
    );
  }
}

class _NoteHubCard extends StatelessWidget {
  const _NoteHubCard({required this.item, required this.onTap});

  final _NoteListItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;
    final lessonTitle = item.lesson?.title ?? 'Saved lesson';
    final timestamp = item.note.atSeconds == null
        ? null
        : _formatSeconds(item.note.atSeconds!);

    return Semantics(
      button: true,
      label: 'Note in $lessonTitle${timestamp == null ? '' : ' at $timestamp'}: '
          '${item.note.body}',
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
                    color: timestamp != null ? colors.accent : colors.primary,
                    child: const SizedBox(width: 4),
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.all(spacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Wrap(
                            spacing: spacing.sm,
                            runSpacing: spacing.xs,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              Text(
                                lessonTitle,
                                style: textTheme.labelMedium?.copyWith(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (timestamp != null)
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: spacing.sm,
                                    vertical: spacing.xs / 2 + 1,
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
                                          size: 13,
                                          color: colors.accent,
                                        ),
                                      ),
                                      Text(
                                        timestamp,
                                        style: textTheme.labelSmall?.copyWith(
                                          color: colors.accent,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures:
                                              AppTypography.tabularFigures,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          SizedBox(height: spacing.sm),
                          Text(
                            item.note.body,
                            style: textTheme.bodyMedium?.copyWith(height: 1.5),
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

String _formatSeconds(int totalSeconds) {
  final safe = totalSeconds < 0 ? 0 : totalSeconds;
  final minutes = safe ~/ 60;
  final seconds = safe % 60;
  return '${minutes.toString().padLeft(2, '0')}:'
      '${seconds.toString().padLeft(2, '0')}';
}
