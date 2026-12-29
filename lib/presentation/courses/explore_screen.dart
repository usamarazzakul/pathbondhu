import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/app_strings.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_motion.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../core/errors/result.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/playback.dart';
import '../shared/course_card.dart';
import '../shared/state_views.dart';
import '../shared/study_top_bar.dart';
import '../state/app_providers.dart';
import '../state/courses_notifier.dart';
import '../state/preferences_notifier.dart';

/// Minimalist searchable, sortable course catalog with lazy SliverList.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  static const String _allCategory = 'All';

  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;
  String _selectedCategory = _allCategory;
  String _draftQuery = '';

  @override
  void initState() {
    super.initState();
    final current = ref.read(catalogQueryProvider);
    if (current.isNotEmpty) {
      _searchCtrl.text = current;
      _draftQuery = current;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value, Duration delay) {
    setState(() => _draftQuery = value);
    _debounce?.cancel();
    _debounce = Timer(delay, () {
      if (!mounted) return;
      ref.read(catalogQueryProvider.notifier).setQuery(value.trim());
    });
  }

  void _submitQuery(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    setState(() => _draftQuery = value);
    ref.read(catalogQueryProvider.notifier).setQuery(trimmed);
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchCtrl.clear();
    setState(() => _draftQuery = '');
    ref.read(catalogQueryProvider.notifier).setQuery('');
  }

  void _clearAllFilters() {
    fireHaptic(context, ref, (h) => h.select);
    _debounce?.cancel();
    _searchCtrl.clear();
    setState(() {
      _draftQuery = '';
      _selectedCategory = _allCategory;
    });
    ref.read(catalogQueryProvider.notifier).setQuery('');
  }

  Future<void> _toggleBookmark(String courseId) async {
    final messenger = ScaffoldMessenger.of(context);
    final res = await ref
        .read(learningRepositoryProvider)
        .toggleBookmark(courseId);
    if (!mounted) return;
    switch (res) {
      case Ok<bool>(:final value):
        fireHaptic(context, ref, (h) => h.commit);
        ref.invalidate(catalogProvider);
        ref.invalidate(myCoursesProvider);
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              value ? 'Saved to bookmarks' : 'Removed from bookmarks',
            ),
          ),
        );
      case Err<bool>(:final failure):
        fireHaptic(context, ref, (h) => h.reject);
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  List<String> _extractCategories(List<CourseEntity> courses) {
    final unique = <String>{
      for (final course in courses)
        if (course.category.trim().isNotEmpty) course.category.trim(),
    }.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return <String>[_allCategory, ...unique];
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final catalogAsync = ref.watch(catalogProvider);
    final query = ref.watch(catalogQueryProvider);
    final sort = ref.watch(catalogSortProvider);
    final spacing = AppSpacing.of(context);
    final motion = AppMotion.of(context);

    final loadedCourses = catalogAsync.value ?? const <CourseEntity>[];
    final categories = _extractCategories(loadedCourses);
    final effectiveCategory = categories.contains(_selectedCategory)
        ? _selectedCategory
        : _allCategory;
    final filtered = effectiveCategory == _allCategory
        ? loadedCourses
        : loadedCourses
              .where((c) => c.category.trim() == effectiveCategory)
              .toList(growable: false);
    final hasActiveFilters =
        query.isNotEmpty || effectiveCategory != _allCategory;

    return Column(
      children: <Widget>[
        StudyTopBar(
          title: s.exploreTitle,
          subtitle: s.exploreSubtitle,
          showBack: false,
          actions: <Widget>[
            StudyCircleIconButton(
              icon: Icons.bookmark_outline_rounded,
              tooltip: 'Saved courses',
              onPressed: () => unawaited(context.push('/bookmarks')),
            ),
          ],
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => ref.invalidate(catalogProvider),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: <Widget>[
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
                            _SearchPillField(
                              hintText: s.searchCoursesHint,
                              controller: _searchCtrl,
                              hasText: _draftQuery.isNotEmpty,
                              onChanged: (v) =>
                                  _onQueryChanged(v, motion.emphasized),
                              onSubmitted: _submitQuery,
                              onClear: _clearSearch,
                            ),
                            if (categories.length > 1) ...<Widget>[
                              SizedBox(height: spacing.md),
                              _ChipRail(
                                children: <Widget>[
                                  for (final category in categories)
                                    _SelectPillChip(
                                      label: category,
                                      selected: effectiveCategory == category,
                                      onSelected: () {
                                        fireHaptic(
                                          context,
                                          ref,
                                          (h) => h.select,
                                        );
                                        setState(
                                          () => _selectedCategory = category,
                                        );
                                      },
                                    ),
                                ],
                              ),
                            ],
                            SizedBox(height: spacing.sm),
                            _SortAndCountRow(
                              selectedSort: sort,
                              resultCount: catalogAsync.hasValue
                                  ? filtered.length
                                  : null,
                              onSelectSort: (option) {
                                fireHaptic(context, ref, (h) => h.select);
                                ref
                                    .read(catalogSortProvider.notifier)
                                    .setSort(option);
                              },
                            ),
                            if (catalogAsync.isLoading &&
                                catalogAsync.hasValue) ...<Widget>[
                              SizedBox(height: spacing.xs),
                              const LinearProgressIndicator(),
                            ],
                          ],
                        ),
                      ),
                    ),
                    ...catalogAsync.when(
                      skipLoadingOnRefresh: true,
                      skipLoadingOnReload: true,
                      loading: () => const <Widget>[
                        SliverToBoxAdapter(child: StateSkeletonList()),
                      ],
                      error: (err, _) => <Widget>[
                        SliverToBoxAdapter(
                          child: StateErrorView(
                            error: err,
                            onRetry: () => ref.invalidate(catalogProvider),
                          ),
                        ),
                      ],
                      data: (_) {
                        if (filtered.isEmpty) {
                          return <Widget>[
                            SliverToBoxAdapter(
                              child: _ExploreEmptyState(
                                query: query,
                                selectedCategory: effectiveCategory,
                                allCategory: _allCategory,
                                hasActiveFilters: hasActiveFilters,
                                onRetry: () => ref.invalidate(catalogProvider),
                                onClearFilters: _clearAllFilters,
                              ),
                            ),
                          ];
                        }
                        return <Widget>[
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              spacing.lg,
                              0,
                              spacing.lg,
                              spacing.dockBottomClearance + spacing.md,
                            ),
                            sliver: SliverList.separated(
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  SizedBox(height: spacing.md),
                              itemBuilder: (context, index) {
                                final course = filtered[index];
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
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchPillField extends StatelessWidget {
  const _SearchPillField({
    required this.hintText,
    required this.controller,
    required this.hasText,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
  });

  final String hintText;
  final TextEditingController controller;
  final bool hasText;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final shapes = AppShapes.of(context);
    final spacing = AppSpacing.of(context);

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: spacing.touchTarget),
      child: TextField(
        controller: controller,
        textInputAction: TextInputAction.search,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        decoration: InputDecoration(
          hintText: hintText,
          filled: true,
          fillColor: colors.surfaceMuted,
          contentPadding: EdgeInsets.symmetric(
            horizontal: spacing.lg,
            vertical: spacing.md,
          ),
          prefixIcon: ExcludeSemantics(
            child: Icon(Icons.search_rounded, color: colors.inkSecondary),
          ),
          suffixIcon: hasText
              ? IconButton(
                  tooltip: 'Clear search',
                  onPressed: onClear,
                  constraints: BoxConstraints(
                    minWidth: spacing.touchTarget,
                    minHeight: spacing.touchTarget,
                  ),
                  icon: Icon(Icons.close_rounded, color: colors.inkSecondary),
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: shapes.pillRadius,
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: shapes.pillRadius,
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: shapes.pillRadius,
            borderSide: BorderSide(color: colors.primary, width: 1.5),
          ),
        ),
      ),
    );
  }
}

class _ChipRail extends StatelessWidget {
  const _ChipRail({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          for (var i = 0; i < children.length; i++) ...<Widget>[
            children[i],
            if (i < children.length - 1) SizedBox(width: spacing.sm),
          ],
        ],
      ),
    );
  }
}

class _SelectPillChip extends StatelessWidget {
  const _SelectPillChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: spacing.touchTarget),
      child: Center(
        widthFactor: 1,
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          materialTapTargetSize: MaterialTapTargetSize.padded,
          showCheckmark: false,
          selectedColor: colors.primary,
          labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: selected ? colors.onPrimary : colors.inkPrimary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
          side: BorderSide.none,
          onSelected: (_) => onSelected(),
        ),
      ),
    );
  }
}

class _SortAndCountRow extends StatelessWidget {
  const _SortAndCountRow({
    required this.selectedSort,
    required this.resultCount,
    required this.onSelectSort,
  });

  final CatalogSort selectedSort;
  final int? resultCount;
  final ValueChanged<CatalogSort> onSelectSort;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _ChipRail(
          children: <Widget>[
            for (final option in CatalogSort.values)
              _SelectPillChip(
                label: option.label,
                selected: selectedSort == option,
                onSelected: () => onSelectSort(option),
              ),
          ],
        ),
        if (resultCount != null) ...<Widget>[
          SizedBox(height: spacing.xs),
          Semantics(
            liveRegion: true,
            child: Text(
              resultCount == 1 ? '1 course' : '$resultCount courses',
              style: textTheme.labelMedium?.copyWith(
                color: colors.inkSecondary,
                fontFeatures: AppTypography.tabularFigures,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ExploreEmptyState extends StatelessWidget {
  const _ExploreEmptyState({
    required this.query,
    required this.selectedCategory,
    required this.allCategory,
    required this.hasActiveFilters,
    required this.onRetry,
    required this.onClearFilters,
  });

  final String query;
  final String selectedCategory;
  final String allCategory;
  final bool hasActiveFilters;
  final VoidCallback onRetry;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    if (!hasActiveFilters) {
      return StateEmptyView(
        icon: Icons.explore_off_outlined,
        title: 'No courses available yet',
        message: 'Pull down or tap retry when you are back online.',
        actionLabel: 'Retry',
        onAction: onRetry,
      );
    }

    final title = query.isNotEmpty
        ? 'No courses match "$query"'
        : 'No courses in $selectedCategory';
    final message = query.isNotEmpty && selectedCategory != allCategory
        ? 'Try clearing your search or choosing a different category.'
        : 'Try another keyword or reset your active filters.';

    return StateEmptyView(
      icon: Icons.filter_alt_off_outlined,
      title: title,
      message: message,
      actionLabel: 'Clear filters',
      onAction: onClearFilters,
    );
  }
}
