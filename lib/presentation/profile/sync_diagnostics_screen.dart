import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../core/errors/error_mapper.dart';
import '../../core/errors/failure.dart';
import '../../core/network/connectivity_service.dart';
import '../../core/network/ws_frame.dart';
import '../../data/models/learning_dto.dart';
import '../../domain/entities/progress.dart';
import '../shared/study_top_bar.dart';
import '../shared/sync_status_chip.dart';
import '../state/app_providers.dart';
import '../state/courses_notifier.dart';
import '../state/preferences_notifier.dart';
import 'profile_screen.dart';

/// Full offline sync engine diagnostics, outbox counts, and live `/health` check.
class SyncDiagnosticsScreen extends ConsumerStatefulWidget {
  const SyncDiagnosticsScreen({super.key});

  @override
  ConsumerState<SyncDiagnosticsScreen> createState() =>
      _SyncDiagnosticsScreenState();
}

class _SyncDiagnosticsScreenState extends ConsumerState<SyncDiagnosticsScreen> {
  bool _syncing = false;
  bool _checkingHealth = false;
  _HealthSnapshot? _health;
  Failure? _healthFailure;

  @override
  void initState() {
    super.initState();
    unawaited(_checkHealth());
  }

  Future<void> _checkHealth() async {
    if (_checkingHealth) return;
    setState(() {
      _checkingHealth = true;
      _healthFailure = null;
    });
    final sw = Stopwatch()..start();
    try {
      final res = await ref.read(apiDioProvider).get<dynamic>('/health');
      sw.stop();
      if (!mounted) return;
      final root = LearningDto.asMap(res.data);
      final data = root['data'] is Map ? LearningDto.asMap(root['data']) : root;
      final status = (data['status'] ?? root['status'] ?? 'ok').toString();
      final tsRaw =
          (data['timestamp'] ?? data['time'] ?? root['timestamp'])?.toString();
      setState(() {
        _health = _HealthSnapshot(
          status: status,
          latencyMs: sw.elapsedMilliseconds,
          timestampRaw: tsRaw,
          parsedTimestamp: tsRaw == null ? null : DateTime.tryParse(tsRaw),
        );
        _checkingHealth = false;
      });
    } on DioException catch (e) {
      sw.stop();
      if (!mounted) return;
      setState(() {
        _healthFailure = ErrorMapper.fromDio(e);
        _checkingHealth = false;
      });
    } on Object catch (e) {
      sw.stop();
      if (!mounted) return;
      setState(() {
        _healthFailure = ErrorMapper.fromException(e);
        _checkingHealth = false;
      });
    }
  }

  Future<void> _handleSyncNow() async {
    if (_syncing) return;
    fireHaptic(context, ref, (h) => h.commit);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _syncing = true);
    await ref.read(syncControllerProvider.notifier).syncNow();
    if (!mounted) return;
    setState(() => _syncing = false);
    final diag = ref.read(syncControllerProvider);
    final message = diag.lastError != null && diag.lastError!.isNotEmpty
        ? diag.lastError!
        : !diag.isOnline
            ? 'Offline — ${diag.pendingCount} update(s) queued locally.'
            : diag.pendingCount > 0
                ? 'Sync ran — ${diag.pendingCount} update(s) still waiting.'
                : 'All synced! ${diag.cachedEntityCount} record(s) up to date.';
    fireHaptic(
      context,
      ref,
      (h) => diag.lastError != null ? h.reject : h.success,
    );
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _handleClearCache() async {
    fireHaptic(context, ref, (h) => h.select);
    final outcome = await showStudyConfirmDialog(
      context: context,
      title: 'Clear local cache?',
      message:
          'Downloaded course and lesson snapshots will be removed and re-fetched when you go online. Pending outbox updates are kept.',
      confirmLabel: 'Clear cache',
      destructive: true,
    );
    if (!mounted) return;
    switch (outcome) {
      case ConfirmAccepted():
        fireHaptic(context, ref, (h) => h.commit);
        final messenger = ScaffoldMessenger.of(context);
        await ref.read(syncControllerProvider.notifier).clearCache();
        if (!mounted) return;
        fireHaptic(context, ref, (h) => h.success);
        messenger.showSnackBar(
          const SnackBar(content: Text('Local cache cleared.')),
        );
      case ConfirmDeclined():
      case ConfirmDismissed():
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final online = ref.watch(isOnlineProvider).value ?? true;
    final ws = ref.watch(wsStatusProvider).value ?? WsStatus.disconnected;
    final pending = ref.watch(pendingSyncCountProvider).value ?? 0;
    final diag = ref.watch(syncControllerProvider);
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    final lastSyncedLabel = diag.lastSyncedAt == null
        ? 'Not yet synced'
        : DateFormat('MMM d, y · h:mm a').format(diag.lastSyncedAt!.toLocal());

    return Scaffold(
      appBar: const StudyTopBar(
        title: 'Sync diagnostics',
        subtitle: 'Offline cache & outbox engine',
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: EdgeInsets.all(spacing.lg),
              children: <Widget>[
                _SyncHeroCard(badgeState: diag.badgeState, pending: pending),
                SizedBox(height: spacing.lg),
                Container(
                  padding: EdgeInsets.all(spacing.lg),
                  decoration: ShapeDecoration(
                    color: colors.surface,
                    shape: shapes.cardShape(
                      side: BorderSide(color: colors.border),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Engine status', style: textTheme.titleMedium),
                      SizedBox(height: spacing.md),
                      _DiagRow(
                        label: 'Connection',
                        value: online ? 'Online' : 'Offline',
                      ),
                      Divider(height: spacing.lg, color: colors.border),
                      _DiagRow(
                        label: 'WebSocket live updates',
                        value: ws.name,
                      ),
                      Divider(height: spacing.lg, color: colors.border),
                      _DiagRow(
                        label: 'Pending outbox queue',
                        value: '$pending item(s)',
                      ),
                      Divider(height: spacing.lg, color: colors.border),
                      _DiagRow(
                        label: 'Cached SQLite records',
                        value: '${diag.cachedEntityCount}',
                      ),
                      Divider(height: spacing.lg, color: colors.border),
                      _DiagRow(
                        label: 'Sync cursor',
                        value: diag.cursor == null ? 'Not synced yet' : 'Saved',
                      ),
                      Divider(height: spacing.lg, color: colors.border),
                      _DiagRow(
                        label: 'Last synced',
                        value: lastSyncedLabel,
                      ),
                      if (diag.lastError != null &&
                          diag.lastError!.isNotEmpty) ...<Widget>[
                        SizedBox(height: spacing.md),
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(spacing.md),
                          decoration: ShapeDecoration(
                            color: colors.statusErrorSoft,
                            shape: shapes.controlShape(
                              side: BorderSide(color: colors.statusError),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              ExcludeSemantics(
                                child: Icon(
                                  Icons.error_outline_rounded,
                                  size: 18,
                                  color: colors.statusError,
                                ),
                              ),
                              SizedBox(width: spacing.sm),
                              Expanded(
                                child: Text(
                                  diag.lastError!,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colors.statusError,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: spacing.lg),
                _HealthCheckCard(
                  loading: _checkingHealth,
                  snapshot: _health,
                  failure: _healthFailure,
                  onCheck: () {
                    fireHaptic(context, ref, (h) => h.select);
                    unawaited(_checkHealth());
                  },
                ),
                SizedBox(height: spacing.lg),
                Wrap(
                  spacing: spacing.sm,
                  runSpacing: spacing.sm,
                  children: <Widget>[
                    ElevatedButton.icon(
                      onPressed: _syncing ? null : _handleSyncNow,
                      icon: _syncing
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colors.onPrimary,
                              ),
                            )
                          : const ExcludeSemantics(
                              child: Icon(Icons.sync_rounded),
                            ),
                      label: Text(_syncing ? 'Syncing...' : 'Sync now'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _handleClearCache,
                      icon: const ExcludeSemantics(
                        child: Icon(Icons.cleaning_services_outlined),
                      ),
                      label: const Text('Clear local cache'),
                    ),
                  ],
                ),
                SizedBox(height: spacing.xxl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HealthSnapshot {
  const _HealthSnapshot({
    required this.status,
    required this.latencyMs,
    this.timestampRaw,
    this.parsedTimestamp,
  });

  final String status;
  final int latencyMs;
  final String? timestampRaw;
  final DateTime? parsedTimestamp;
}

class _SyncHeroCard extends StatelessWidget {
  const _SyncHeroCard({required this.badgeState, required this.pending});

  final SyncBadgeState badgeState;
  final int pending;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    final (IconData icon, String headline, String detail, Color fg, Color bg) =
        switch (badgeState) {
          SyncBadgeState.synced => (
            Icons.cloud_done_outlined,
            'All synced',
            'Your progress and notes are safely backed up.',
            colors.statusSynced,
            colors.statusSyncedSoft,
          ),
          SyncBadgeState.pending => (
            Icons.cloud_upload_outlined,
            pending == 1 ? '1 update waiting' : '$pending updates waiting',
            'Queued locally and ready to push when reachable.',
            colors.statusPending,
            colors.statusPendingSoft,
          ),
          SyncBadgeState.offline => (
            Icons.cloud_off_outlined,
            'Offline mode',
            'Showing saved snapshots. Edits queue automatically.',
            colors.statusOffline,
            colors.statusOfflineSoft,
          ),
          SyncBadgeState.error => (
            Icons.error_outline_rounded,
            'Sync needs retry',
            'Your local data is safe. Retry when your network stabilizes.',
            colors.statusError,
            colors.statusErrorSoft,
          ),
        };

    return Container(
      padding: EdgeInsets.all(spacing.lg),
      decoration: ShapeDecoration(
        color: bg,
        shape: shapes.heroShape(side: BorderSide(color: fg)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 52,
            height: 52,
            decoration: ShapeDecoration(
              color: colors.surface,
              shape: shapes.pillShape(),
            ),
            child: ExcludeSemantics(child: Icon(icon, size: 28, color: fg)),
          ),
          SizedBox(width: spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(headline, style: textTheme.headlineMedium),
                SizedBox(height: spacing.xs),
                Text(detail, style: textTheme.bodyMedium),
                SizedBox(height: spacing.md),
                SyncStatusChip(state: badgeState, pendingCount: pending),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HealthCheckCard extends StatelessWidget {
  const _HealthCheckCard({
    required this.loading,
    required this.snapshot,
    required this.failure,
    required this.onCheck,
  });

  final bool loading;
  final _HealthSnapshot? snapshot;
  final Failure? failure;
  final VoidCallback onCheck;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    final tsDisplay = switch (snapshot) {
      final s? when s.parsedTimestamp != null => DateFormat(
        'MMM d, y · h:mm:ss a',
      ).format(s.parsedTimestamp!.toLocal()),
      final s? when s.timestampRaw != null && s.timestampRaw!.isNotEmpty =>
        s.timestampRaw!,
      _ => 'Not provided',
    };

    return Container(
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
              Text('API health check', style: textTheme.titleMedium),
              TextButton.icon(
                onPressed: loading ? null : onCheck,
                icon: loading
                    ? SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.primary,
                        ),
                      )
                    : const ExcludeSemantics(
                        child: Icon(Icons.refresh_rounded, size: 18),
                      ),
                label: Text(loading ? 'Checking...' : 'Run check'),
              ),
            ],
          ),
          SizedBox(height: spacing.sm),
          if (loading && snapshot == null && failure == null)
            Text('Pinging GET /health...', style: textTheme.bodySmall)
          else if (failure != null)
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(spacing.md),
              decoration: ShapeDecoration(
                color: colors.statusErrorSoft,
                shape: shapes.controlShape(
                  side: BorderSide(color: colors.statusError),
                ),
              ),
              child: Text(
                failure!.message,
                style: textTheme.bodySmall?.copyWith(color: colors.statusError),
              ),
            )
          else if (snapshot != null) ...<Widget>[
            _DiagRow(label: 'Server status', value: snapshot!.status),
            Divider(height: spacing.lg, color: colors.border),
            _DiagRow(
              label: 'Response latency',
              value: '${snapshot!.latencyMs} ms',
            ),
            Divider(height: spacing.lg, color: colors.border),
            _DiagRow(label: 'Server timestamp', value: tsDisplay),
          ] else
            Text('Tap Run check to test server reachability.', style: textTheme.bodySmall),
        ],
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
    final colors = AppColors.of(context);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.of(context).md,
      runSpacing: AppSpacing.of(context).xs,
      children: <Widget>[
        Text(
          label,
          style: textTheme.bodyMedium?.copyWith(color: colors.inkSecondary),
        ),
        Text(
          value,
          style: textTheme.titleSmall?.copyWith(
            fontFeatures: AppTypography.tabularFigures,
          ),
        ),
      ],
    );
  }
}
