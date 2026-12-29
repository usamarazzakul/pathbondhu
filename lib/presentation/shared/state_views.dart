import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/errors/error_mapper.dart';

/// Layout-matched muted skeleton shown during cold loads.
class StateSkeletonList extends StatelessWidget {
  const StateSkeletonList({super.key, this.itemCount = 3});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);

    return ListView.separated(
      padding: EdgeInsets.all(spacing.lg),
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: itemCount,
      separatorBuilder: (_, _) => SizedBox(height: spacing.md),
      itemBuilder: (_, _) => Semantics(
        label: 'Loading content',
        child: Container(
          padding: EdgeInsets.all(spacing.lg),
          decoration: ShapeDecoration(
            color: colors.surface,
            shape: shapes.cardShape(side: BorderSide(color: colors.border)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                height: 16,
                width: 180,
                decoration: ShapeDecoration(
                  color: colors.surfaceMuted,
                  shape: shapes.pillShape(),
                ),
              ),
              SizedBox(height: spacing.sm),
              Container(
                height: 12,
                width: double.infinity,
                decoration: ShapeDecoration(
                  color: colors.surfaceMuted,
                  shape: shapes.pillShape(),
                ),
              ),
              SizedBox(height: spacing.md),
              Container(
                height: 8,
                width: 120,
                decoration: ShapeDecoration(
                  color: colors.surfaceMuted,
                  shape: shapes.pillShape(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Calm empty state distinguishing "nothing yet" from "no filter match".
class StateEmptyView extends StatelessWidget {
  const StateEmptyView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: EdgeInsets.all(spacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ExcludeSemantics(
                child: Icon(icon, size: 48, color: colors.inkSecondary),
              ),
              SizedBox(height: spacing.md),
              Text(title, style: textTheme.titleLarge, textAlign: TextAlign.center),
              SizedBox(height: spacing.sm),
              Text(
                message,
                style: textTheme.bodyMedium?.copyWith(color: colors.inkSecondary),
                textAlign: TextAlign.center,
              ),
              if (actionLabel != null && onAction != null) ...<Widget>[
                SizedBox(height: spacing.lg),
                ElevatedButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Error state displaying a typed `Failure` message (never raw exceptions).
class StateErrorView extends StatelessWidget {
  const StateErrorView({
    super.key,
    required this.error,
    required this.onRetry,
  });

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final failure = ErrorMapper.fromException(error);
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: EdgeInsets.all(spacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ExcludeSemantics(
                child: Icon(
                  Icons.cloud_off_outlined,
                  size: 48,
                  color: colors.statusError,
                ),
              ),
              SizedBox(height: spacing.md),
              Text(
                'Could not load right now',
                style: textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              SizedBox(height: spacing.sm),
              Text(
                failure.message,
                style: textTheme.bodyMedium?.copyWith(color: colors.inkSecondary),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: spacing.lg),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
