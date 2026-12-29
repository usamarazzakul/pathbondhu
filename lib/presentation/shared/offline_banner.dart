import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/l10n/app_strings.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/network/connectivity_service.dart';

/// Slim non-alarmist notice shown at the top of the shell when offline.
class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOnline = ref.watch(isOnlineProvider).value ?? true;
    if (isOnline) return const SizedBox.shrink();

    final s = ref.watch(stringsProvider);
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);

    return Semantics(
      liveRegion: true,
      label: 'You are offline. Showing saved lessons.',
      child: Material(
        color: colors.statusPendingSoft,
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: spacing.lg,
            vertical: spacing.sm,
          ),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.border)),
          ),
          child: Row(
            children: <Widget>[
              Container(
                padding: EdgeInsets.all(spacing.xs),
                decoration: ShapeDecoration(
                  color: colors.surface,
                  shape: shapes.pillShape(),
                ),
                child: ExcludeSemantics(
                  child: Icon(
                    Icons.cloud_off_outlined,
                    size: 16,
                    color: colors.statusPending,
                  ),
                ),
              ),
              SizedBox(width: spacing.sm),
              Expanded(
                child: Text(
                  s.offlineBanner,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.inkPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
