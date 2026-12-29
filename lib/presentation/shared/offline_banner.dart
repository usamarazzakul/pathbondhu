import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/network/connectivity_service.dart';

/// Slim non-alarmist banner shown at the top of the shell when offline.
class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOnline = ref.watch(isOnlineProvider).value ?? true;
    if (isOnline) return const SizedBox.shrink();

    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);

    return Semantics(
      liveRegion: true,
      label: 'You are offline. Showing saved lessons.',
      child: Material(
        color: colors.statusOfflineSoft,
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
              ExcludeSemantics(
                child: Icon(
                  Icons.cloud_off_outlined,
                  size: 18,
                  color: colors.statusOffline,
                ),
              ),
              SizedBox(width: spacing.sm),
              Expanded(
                child: Text(
                  "You're offline — showing saved lessons.",
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.inkPrimary,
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
