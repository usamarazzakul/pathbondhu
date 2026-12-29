import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../core/network/connectivity_service.dart';
import '../../core/network/ws_frame.dart';
import '../shared/sync_status_chip.dart';
import '../state/app_providers.dart';
import '../state/auth_notifier.dart';
import '../state/courses_notifier.dart';

/// Account & live Sync Diagnostics screen proving offline-first durability.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider.select((s) => s.value));
    final online = ref.watch(isOnlineProvider).value ?? true;
    final ws = ref.watch(wsStatusProvider).value ?? WsStatus.disconnected;
    final pending = ref.watch(pendingSyncCountProvider).value ?? 0;
    final diag = ref.watch(syncControllerProvider);

    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: EdgeInsets.all(spacing.lg),
          children: <Widget>[
            Text('Profile & Sync', style: textTheme.headlineMedium),
            SizedBox(height: spacing.lg),
            Container(
              padding: EdgeInsets.all(spacing.lg),
              decoration: ShapeDecoration(
                color: colors.surface,
                shape: shapes.cardShape(side: BorderSide(color: colors.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(user?.name ?? 'Student', style: textTheme.titleLarge),
                  SizedBox(height: spacing.xs),
                  Text(user?.email ?? '', style: textTheme.bodySmall),
                ],
              ),
            ),
            SizedBox(height: spacing.lg),
            Container(
              padding: EdgeInsets.all(spacing.lg),
              decoration: ShapeDecoration(
                color: colors.surface,
                shape: shapes.cardShape(side: BorderSide(color: colors.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: spacing.sm,
                    runSpacing: spacing.sm,
                    children: <Widget>[
                      Text('Sync diagnostics', style: textTheme.titleLarge),
                      SyncStatusChip(state: diag.badgeState, pendingCount: pending),
                    ],
                  ),
                  SizedBox(height: spacing.md),
                  _DiagRow(label: 'Connection', value: online ? 'Online' : 'Offline'),
                  _DiagRow(label: 'Live updates (WS)', value: ws.name),
                  _DiagRow(label: 'Pending queue', value: '$pending item(s)'),
                  _DiagRow(
                    label: 'Cached records',
                    value: '${diag.cachedEntityCount}',
                  ),
                  _DiagRow(
                    label: 'Sync cursor',
                    value: diag.cursor == null ? 'Not synced yet' : 'Saved',
                  ),
                  if (diag.lastError != null) ...<Widget>[
                    SizedBox(height: spacing.sm),
                    Text(
                      diag.lastError!,
                      style: textTheme.bodySmall?.copyWith(color: colors.statusError),
                    ),
                  ],
                  SizedBox(height: spacing.md),
                  Wrap(
                    spacing: spacing.sm,
                    runSpacing: spacing.sm,
                    children: <Widget>[
                      ElevatedButton.icon(
                        onPressed: () => unawaited(
                          ref.read(syncControllerProvider.notifier).syncNow(),
                        ),
                        icon: const Icon(Icons.sync_rounded),
                        label: const Text('Sync now'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => unawaited(
                          ref.read(syncControllerProvider.notifier).clearCache(),
                        ),
                        icon: const Icon(Icons.cleaning_services_outlined),
                        label: const Text('Clear cache'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: spacing.xl),
            OutlinedButton.icon(
              onPressed: () => unawaited(ref.read(authProvider.notifier).logout()),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Sign out (wipes local data)'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DiagRow extends StatelessWidget {
  const _DiagRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.of(context).xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(label, style: textTheme.bodyMedium),
          Text(
            value,
            style: textTheme.titleSmall?.copyWith(
              fontFeatures: AppTypography.tabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}
