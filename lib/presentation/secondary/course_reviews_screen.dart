import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../core/errors/error_mapper.dart';
import '../../data/models/learning_dto.dart';
import '../shared/state_views.dart';
import '../shared/study_top_bar.dart';
import '../state/app_providers.dart';

/// Displays course rating summary, student reviews, and a review composer sheet.
class CourseReviewsScreen extends ConsumerStatefulWidget {
  const CourseReviewsScreen({super.key, required this.courseId});

  final String courseId;

  @override
  ConsumerState<CourseReviewsScreen> createState() =>
      _CourseReviewsScreenState();
}

class _CourseReviewsScreenState extends ConsumerState<CourseReviewsScreen> {
  List<_ReviewItem> _reviews = const <_ReviewItem>[];
  double? _average;
  int _count = 0;
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = _reviews.isEmpty;
      _error = null;
    });
    try {
      final res = await ref
          .read(apiDioProvider)
          .get<dynamic>('/courses/${widget.courseId}/reviews');
      final rawData = LearningDto.asMap(res.data)['data'];
      final List<Map<String, dynamic>> rawList;
      double? avg;
      int? count;
      if (rawData is Map<Object?, Object?>) {
        final dataMap = LearningDto.asMap(rawData);
        rawList = LearningDto.asMapList(dataMap['reviews'] ?? dataMap['items']);
        avg = (dataMap['ratingAverage'] ?? dataMap['average']) is num
            ? ((dataMap['ratingAverage'] ?? dataMap['average']) as num)
                  .toDouble()
            : null;
        count = (dataMap['ratingCount'] ?? dataMap['count']) is num
            ? ((dataMap['ratingCount'] ?? dataMap['count']) as num).toInt()
            : null;
      } else {
        rawList = LearningDto.asMapList(rawData);
      }
      final items = rawList
          .map(_ReviewItem.fromJson)
          .toList(growable: false);
      final computedAvg = avg ??
          (items.isEmpty
              ? null
              : items.map((r) => r.rating).reduce((a, b) => a + b) /
                    items.length);
      if (!mounted) return;
      setState(() {
        _reviews = items;
        _average = computedAvg;
        _count = count ?? items.length;
        _loading = false;
      });
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ErrorMapper.fromDio(e);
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

  Future<void> _openComposer() async {
    final messenger = ScaffoldMessenger.of(context);
    final draft = await showModalBottomSheet<_ReviewDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.of(context).surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: AppShapes.of(context).heroRadius.topLeft,
        ),
      ),
      builder: (_) => const _ReviewComposerSheet(),
    );
    if (draft == null || !mounted) return;
    try {
      await ref.read(apiDioProvider).put<dynamic>(
        '/courses/${widget.courseId}/review',
        data: <String, dynamic>{
          'rating': draft.rating,
          'comment': draft.comment,
        },
      );
      if (!mounted) return;
      messenger.showSnackBar(const SnackBar(content: Text('Review saved.')));
      await _load();
    } on DioException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(ErrorMapper.fromDio(e).message)),
      );
    } on Object catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(ErrorMapper.fromException(e).message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Scaffold(
      backgroundColor: colors.canvas,
      appBar: StudyTopBar(
        title: 'Reviews',
        subtitle: _loading || _error != null ? null : '$_count ratings',
      ),
      body: SafeArea(
        top: false,
        child: _ReviewsBody(
          loading: _loading,
          error: _error,
          average: _average,
          count: _count,
          reviews: _reviews,
          onRetry: _load,
          onRefresh: _load,
          onWriteReview: _openComposer,
        ),
      ),
    );
  }
}

final class _ReviewDraft {
  const _ReviewDraft({required this.rating, required this.comment});
  final int rating;
  final String comment;
}

final class _ReviewItem {
  const _ReviewItem({
    required this.authorName,
    required this.rating,
    required this.comment,
    this.createdAt,
  });

  final String authorName;
  final int rating;
  final String comment;
  final DateTime? createdAt;

  factory _ReviewItem.fromJson(Map<String, dynamic> json) {
    final userMap = LearningDto.asMap(json['user']);
    final author = json['userName']?.toString() ??
        json['authorName']?.toString() ??
        userMap['name']?.toString() ??
        'Student';
    return _ReviewItem(
      authorName: author.isEmpty ? 'Student' : author,
      rating: ((json['rating'] as num?)?.toInt() ?? 0).clamp(0, 5),
      comment: json['comment']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    );
  }
}

class _ReviewsBody extends StatelessWidget {
  const _ReviewsBody({
    required this.loading,
    required this.error,
    required this.average,
    required this.count,
    required this.reviews,
    required this.onRetry,
    required this.onRefresh,
    required this.onWriteReview,
  });

  final bool loading;
  final Object? error;
  final double? average;
  final int count;
  final List<_ReviewItem> reviews;
  final VoidCallback onRetry;
  final Future<void> Function() onRefresh;
  final VoidCallback onWriteReview;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    if (loading) return const StateSkeletonList(itemCount: 3);
    if (error != null) return StateErrorView(error: error!, onRetry: onRetry);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: RefreshIndicator(
          onRefresh: onRefresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: <Widget>[
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  spacing.lg,
                  spacing.lg,
                  spacing.lg,
                  spacing.lg,
                ),
                sliver: SliverToBoxAdapter(
                  child: _ReviewsSummaryCard(
                    average: average,
                    count: count,
                    onWriteReview: onWriteReview,
                  ),
                ),
              ),
              if (reviews.isEmpty)
                const SliverToBoxAdapter(
                  child: StateEmptyView(
                    icon: Icons.rate_review_outlined,
                    title: 'No reviews yet',
                    message: 'Be the first student to share feedback on this course.',
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    spacing.lg,
                    0,
                    spacing.lg,
                    spacing.lg,
                  ),
                  sliver: SliverList.separated(
                    itemCount: reviews.length,
                    separatorBuilder: (_, _) => SizedBox(height: spacing.md),
                    itemBuilder: (_, index) => _ReviewCard(review: reviews[index]),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewsSummaryCard extends StatelessWidget {
  const _ReviewsSummaryCard({
    required this.average,
    required this.count,
    required this.onWriteReview,
  });

  final double? average;
  final int count;
  final VoidCallback onWriteReview;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;
    final avgLabel = average == null ? '—' : average!.toStringAsFixed(1);

    return Container(
      padding: EdgeInsets.all(spacing.lg),
      decoration: ShapeDecoration(
        color: colors.surface,
        shape: shapes.cardShape(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                avgLabel,
                style: textTheme.headlineLarge?.copyWith(
                  fontFeatures: AppTypography.tabularFigures,
                ),
              ),
              SizedBox(width: spacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _StarRow(rating: (average ?? 0).round(), size: 20),
                    SizedBox(height: spacing.xs),
                    Text(
                      '$count review${count == 1 ? '' : 's'}',
                      style: textTheme.bodySmall?.copyWith(
                        fontFeatures: AppTypography.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: spacing.md),
          ElevatedButton.icon(
            onPressed: onWriteReview,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Write a review'),
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.review});

  final _ReviewItem review;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;
    final dateLabel = review.createdAt == null
        ? null
        : DateFormat.yMMMd().format(review.createdAt!.toLocal());

    return Container(
      padding: EdgeInsets.all(spacing.lg),
      decoration: ShapeDecoration(
        color: colors.surface,
        shape: shapes.cardShape(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(review.authorName, style: textTheme.titleSmall),
              ),
              if (dateLabel != null)
                Text(dateLabel, style: textTheme.bodySmall),
            ],
          ),
          SizedBox(height: spacing.xs),
          _StarRow(rating: review.rating, size: 16),
          if (review.comment.trim().isNotEmpty) ...<Widget>[
            SizedBox(height: spacing.sm),
            Text(review.comment, style: textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}

class _StarRow extends StatelessWidget {
  const _StarRow({required this.rating, required this.size});

  final int rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      label: '$rating out of 5 stars',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List<Widget>.generate(
            5,
            (index) => Icon(
              index < rating ? Icons.star_rounded : Icons.star_outline_rounded,
              size: size,
              color: index < rating ? colors.accent : colors.inkSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _ReviewComposerSheet extends StatefulWidget {
  const _ReviewComposerSheet();

  @override
  State<_ReviewComposerSheet> createState() => _ReviewComposerSheetState();
}

class _ReviewComposerSheetState extends State<_ReviewComposerSheet> {
  final TextEditingController _commentCtrl = TextEditingController();
  int _rating = 5;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          spacing.lg,
          spacing.lg,
          spacing.lg,
          spacing.lg + bottomInset,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Write a review', style: textTheme.titleLarge),
            SizedBox(height: spacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List<Widget>.generate(5, (index) {
                final star = index + 1;
                final selected = star <= _rating;
                return Semantics(
                  button: true,
                  selected: star == _rating,
                  label: '$star star${star == 1 ? '' : 's'}',
                  child: InkWell(
                    onTap: () => setState(() => _rating = star),
                    customBorder: shapes.pillShape(),
                    child: SizedBox(
                      width: spacing.touchTarget,
                      height: spacing.touchTarget,
                      child: ExcludeSemantics(
                        child: Icon(
                          selected
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 32,
                          color: selected
                              ? colors.accent
                              : colors.inkSecondary,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            SizedBox(height: spacing.md),
            TextField(
              controller: _commentCtrl,
              minLines: 3,
              maxLines: 5,
              decoration: InputDecoration(
                hintText: 'Share what helped you learn...',
                filled: true,
                fillColor: colors.canvas,
                border: OutlineInputBorder(
                  borderRadius: shapes.controlRadius,
                  borderSide: BorderSide(color: colors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: shapes.controlRadius,
                  borderSide: BorderSide(color: colors.border),
                ),
              ),
            ),
            SizedBox(height: spacing.md),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(
                _ReviewDraft(
                  rating: _rating,
                  comment: _commentCtrl.text.trim(),
                ),
              ),
              child: const Text('Submit review'),
            ),
          ],
        ),
      ),
    );
  }
}
