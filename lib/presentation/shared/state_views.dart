import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_motion.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/errors/error_mapper.dart';

/// Layout-matched pulsing skeleton shown during cold loads (reduced-motion safe).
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
          decoration: ShapeDecoration(
            color: colors.surface,
            shape: shapes.cardShape(side: BorderSide(color: colors.border)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                height: 44,
                decoration: BoxDecoration(
                  color: colors.surfaceMuted,
                  borderRadius: BorderRadius.vertical(
                    top: shapes.cardRadius.topLeft,
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(spacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _SkeletonBar(width: 200, height: 16, colors: colors, shapes: shapes),
                    SizedBox(height: spacing.sm),
                    _SkeletonBar(width: double.infinity, height: 12, colors: colors, shapes: shapes),
                    SizedBox(height: spacing.md),
                    _SkeletonBar(width: 110, height: 8, colors: colors, shapes: shapes),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SkeletonBar extends StatelessWidget {
  const _SkeletonBar({
    required this.width,
    required this.height,
    required this.colors,
    required this.shapes,
  });

  final double width;
  final double height;
  final AppColors colors;
  final AppShapes shapes;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final bar = Container(
      width: width,
      height: height,
      decoration: ShapeDecoration(
        color: colors.surfaceMuted,
        shape: shapes.pillShape(),
      ),
    );
    if (reduce) return bar;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.55, end: 1.0),
      duration: AppMotion.of(context).emphasized,
      curve: AppMotion.of(context).enterCurve,
      builder: (_, value, child) => Opacity(opacity: value, child: child),
      child: bar,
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
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: EdgeInsets.all(spacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 72,
                height: 72,
                decoration: ShapeDecoration(
                  color: colors.primarySoft,
                  shape: shapes.pillShape(),
                ),
                child: ExcludeSemantics(
                  child: Icon(icon, size: 32, color: colors.primary),
                ),
              ),
              SizedBox(height: spacing.lg),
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
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: EdgeInsets.all(spacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 72,
                height: 72,
                decoration: ShapeDecoration(
                  color: colors.statusErrorSoft,
                  shape: shapes.pillShape(),
                ),
                child: ExcludeSemantics(
                  child: Icon(
                    Icons.cloud_off_outlined,
                    size: 32,
                    color: colors.statusError,
                  ),
                ),
              ),
              SizedBox(height: spacing.lg),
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
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
