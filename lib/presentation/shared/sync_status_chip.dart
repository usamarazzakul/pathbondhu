import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../domain/entities/progress.dart';

/// 3-channel status pill (icon + label + derived color) — never color alone.
class SyncStatusChip extends StatelessWidget {
  const SyncStatusChip({
    super.key,
    required this.state,
    this.pendingCount = 0,
    this.onTap,
  });

  final SyncBadgeState state;
  final int pendingCount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final bold = MediaQuery.boldTextOf(context);

    final (IconData icon, String label, Color fg, Color bg) = switch (state) {
      SyncBadgeState.synced => (
        Icons.cloud_done_outlined,
        'Synced',
        colors.statusSynced,
        colors.statusSyncedSoft,
      ),
      SyncBadgeState.pending => (
        Icons.cloud_upload_outlined,
        pendingCount > 0 ? '$pendingCount pending sync' : 'Pending sync',
        colors.statusPending,
        colors.statusPendingSoft,
      ),
      SyncBadgeState.offline => (
        Icons.cloud_off_outlined,
        'Saved offline',
        colors.statusOffline,
        colors.statusOfflineSoft,
      ),
      SyncBadgeState.error => (
        Icons.error_outline,
        'Retry sync',
        colors.statusError,
        colors.statusErrorSoft,
      ),
    };

    final chip = Container(
      padding: EdgeInsets.symmetric(
        horizontal: spacing.md,
        vertical: spacing.xs + 2,
      ),
      decoration: ShapeDecoration(
        color: bg,
        shape: shapes.pillShape(side: BorderSide(color: fg)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ExcludeSemantics(child: Icon(icon, size: 16, color: fg)),
          SizedBox(width: spacing.xs + 2),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: fg,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    return Semantics(
      liveRegion: true,
      button: onTap != null,
      label: label,
      child: onTap == null
          ? chip
          : InkWell(
              onTap: onTap,
              customBorder: shapes.pillShape(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: spacing.touchTarget),
                child: Center(widthFactor: 1, child: chip),
              ),
            ),
    );
  }
}
