import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_tokens.dart';
import '../../domain/entities/playback.dart';
import '../shared/course_card.dart';
import '../shared/state_views.dart';
import '../state/courses_notifier.dart';

/// Searchable course catalog reading from SQLite cache when offline.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catalogAsync = ref.watch(catalogProvider);
    final query = ref.watch(catalogQueryProvider);
    final sort = ref.watch(catalogSortProvider);
    final spacing = AppSpacing.of(context);
    final textTheme = Theme.of(context).textTheme;

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(catalogProvider),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: EdgeInsets.all(spacing.lg),
            children: <Widget>[
              Text('Explore', style: textTheme.headlineMedium),
              SizedBox(height: spacing.md),
              TextField(
                controller: _searchCtrl,
                textInputAction: TextInputAction.search,
                onSubmitted: (v) =>
                    ref.read(catalogQueryProvider.notifier).setQuery(v),
                decoration: InputDecoration(
                  hintText: 'Search courses or topics',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchCtrl.clear();
                            ref.read(catalogQueryProvider.notifier).setQuery('');
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
              SizedBox(height: spacing.md),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    for (final option in CatalogSort.values) ...<Widget>[
                      ChoiceChip(
                        label: Text(option.label),
                        selected: sort == option,
                        onSelected: (_) => ref
                            .read(catalogSortProvider.notifier)
                            .setSort(option),
                      ),
                      SizedBox(width: spacing.sm),
                    ],
                  ],
                ),
              ),
              SizedBox(height: spacing.lg),
              catalogAsync.when(
                loading: () => const StateSkeletonList(),
                error: (err, _) => StateErrorView(
                  error: err,
                  onRetry: () => ref.invalidate(catalogProvider),
                ),
                data: (courses) {
                  if (courses.isEmpty) {
                    return StateEmptyView(
                      icon: Icons.explore_off_outlined,
                      title: query.isEmpty
                          ? 'No courses available yet'
                          : 'No courses match "$query"',
                      message: query.isEmpty
                          ? 'Pull to refresh when you are back online.'
                          : 'Try a different keyword or clear the search.',
                      actionLabel: query.isEmpty ? 'Retry' : 'Clear search',
                      onAction: () {
                        if (query.isEmpty) {
                          ref.invalidate(catalogProvider);
                        } else {
                          _searchCtrl.clear();
                          ref.read(catalogQueryProvider.notifier).setQuery('');
                        }
                      },
                    );
                  }
                  return Column(
                    children: <Widget>[
                      for (final course in courses) ...<Widget>[
                        CourseSummaryCard(
                          course: course,
                          onTap: () => context.push('/course/${course.id}'),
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
