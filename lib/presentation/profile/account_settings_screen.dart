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
import '../../core/storage/token_store.dart';
import '../../data/models/auth_dto.dart';
import '../../data/models/learning_dto.dart';
import '../shared/study_top_bar.dart';
import '../state/app_providers.dart';
import '../state/auth_notifier.dart';
import '../state/preferences_notifier.dart';
import 'profile_screen.dart';

/// Account management: profile name, password change, and active device sessions.
class AccountSettingsScreen extends ConsumerStatefulWidget {
  const AccountSettingsScreen({super.key});

  @override
  ConsumerState<AccountSettingsScreen> createState() =>
      _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends ConsumerState<AccountSettingsScreen> {
  final _nameFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _savingName = false;
  Failure? _nameFailure;

  bool _savingPassword = false;
  Failure? _passwordFailure;
  bool _obscureCurrent = true;
  bool _obscureNew = true;

  bool _loadingSessions = false;
  Failure? _sessionsFailure;
  List<_SessionItem> _sessions = const <_SessionItem>[];
  String? _currentSessionId;
  String? _revokingId;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).value;
    _nameController = TextEditingController(text: user?.name ?? '');
    unawaited(_loadSessions());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    if (!(_nameFormKey.currentState?.validate() ?? false) || _savingName) return;
    fireHaptic(context, ref, (h) => h.commit);
    final messenger = ScaffoldMessenger.of(context);
    final trimmed = _nameController.text.trim();
    setState(() {
      _savingName = true;
      _nameFailure = null;
    });
    try {
      final res = await ref
          .read(apiDioProvider)
          .patch<dynamic>('/me', data: <String, dynamic>{'name': trimmed});
      final root = LearningDto.asMap(res.data);
      final data = root['data'] is Map ? LearningDto.asMap(root['data']) : root;
      if (data['id'] != null) {
        final updated = AuthDto.parseUser(data);
        await ref
            .read(localCacheStoreProvider)
            .put('me_user', 'current', AuthDto.userToJson(updated));
      } else {
        final current = ref.read(authProvider).value;
        if (current != null) {
          final json = AuthDto.userToJson(current)..['name'] = trimmed;
          await ref
              .read(localCacheStoreProvider)
              .put('me_user', 'current', json);
        }
      }
      ref.invalidate(authProvider);
      if (!mounted) return;
      setState(() => _savingName = false);
      fireHaptic(context, ref, (h) => h.success);
      messenger.showSnackBar(
        const SnackBar(content: Text('Profile name updated.')),
      );
    } on DioException catch (e) {
      if (!mounted) return;
      fireHaptic(context, ref, (h) => h.reject);
      setState(() {
        _nameFailure = ErrorMapper.fromDio(e);
        _savingName = false;
      });
    } on Object catch (e) {
      if (!mounted) return;
      fireHaptic(context, ref, (h) => h.reject);
      setState(() {
        _nameFailure = ErrorMapper.fromException(e);
        _savingName = false;
      });
    }
  }

  Future<void> _changePassword() async {
    if (!(_passwordFormKey.currentState?.validate() ?? false) ||
        _savingPassword) {
      return;
    }
    fireHaptic(context, ref, (h) => h.commit);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _savingPassword = true;
      _passwordFailure = null;
    });
    try {
      await ref.read(apiDioProvider).post<dynamic>(
        '/me/password',
        data: <String, dynamic>{
          'currentPassword': _currentPasswordController.text,
          'newPassword': _newPasswordController.text,
        },
      );
      if (!mounted) return;
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      setState(() => _savingPassword = false);
      fireHaptic(context, ref, (h) => h.success);
      messenger.showSnackBar(
        const SnackBar(content: Text('Password changed successfully.')),
      );
    } on DioException catch (e) {
      if (!mounted) return;
      fireHaptic(context, ref, (h) => h.reject);
      setState(() {
        _passwordFailure = ErrorMapper.fromDio(e);
        _savingPassword = false;
      });
    } on Object catch (e) {
      if (!mounted) return;
      fireHaptic(context, ref, (h) => h.reject);
      setState(() {
        _passwordFailure = ErrorMapper.fromException(e);
        _savingPassword = false;
      });
    }
  }

  Future<void> _loadSessions() async {
    if (_loadingSessions) return;
    setState(() {
      _loadingSessions = true;
      _sessionsFailure = null;
    });
    try {
      final tokens = await ref.read(tokenStoreProvider).readTokens();
      final res = await ref.read(apiDioProvider).get<dynamic>('/auth/sessions');
      final root = LearningDto.asMap(res.data);
      final rawData = root['data'];
      final list = rawData is List<Object?>
          ? LearningDto.asMapList(rawData)
          : LearningDto.asMapList(LearningDto.asMap(rawData)['sessions']);
      final currentId = tokens?.sessionId;
      final parsed = list
          .map((m) => _SessionItem.fromJson(m, currentSessionId: currentId))
          .toList(growable: false);
      if (!mounted) return;
      setState(() {
        _currentSessionId = currentId;
        _sessions = parsed;
        _loadingSessions = false;
      });
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _sessionsFailure = ErrorMapper.fromDio(e);
        _loadingSessions = false;
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _sessionsFailure = ErrorMapper.fromException(e);
        _loadingSessions = false;
      });
    }
  }

  Future<void> _revokeSession(_SessionItem session) async {
    if (_revokingId != null) return;
    fireHaptic(context, ref, (h) => h.select);
    final outcome = await showStudyConfirmDialog(
      context: context,
      title: 'Revoke device session?',
      message:
          '${session.deviceName} will be signed out and must log in again.',
      confirmLabel: 'Revoke',
      destructive: true,
    );
    if (!mounted) return;
    switch (outcome) {
      case ConfirmAccepted():
        break;
      case ConfirmDeclined():
      case ConfirmDismissed():
        return;
    }

    fireHaptic(context, ref, (h) => h.commit);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _revokingId = session.id);
    try {
      await ref.read(apiDioProvider).delete<dynamic>(
        '/auth/sessions/${session.id}',
      );
      if (!mounted) return;
      setState(() {
        _sessions = _sessions
            .where((item) => item.id != session.id)
            .toList(growable: false);
        _revokingId = null;
      });
      fireHaptic(context, ref, (h) => h.success);
      messenger.showSnackBar(
        SnackBar(content: Text('Signed out ${session.deviceName}.')),
      );
    } on DioException catch (e) {
      final f = ErrorMapper.fromDio(e);
      if (!mounted) return;
      fireHaptic(context, ref, (h) => h.reject);
      setState(() => _revokingId = null);
      messenger.showSnackBar(SnackBar(content: Text(f.message)));
    } on Object catch (e) {
      final f = ErrorMapper.fromException(e);
      if (!mounted) return;
      fireHaptic(context, ref, (h) => h.reject);
      setState(() => _revokingId = null);
      messenger.showSnackBar(SnackBar(content: Text(f.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: const StudyTopBar(
        title: 'Account & devices',
        subtitle: 'Profile, password & sessions',
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: EdgeInsets.all(spacing.lg),
              children: <Widget>[
                Container(
                  padding: EdgeInsets.all(spacing.lg),
                  decoration: ShapeDecoration(
                    color: colors.surface,
                    shape: shapes.cardShape(
                      side: BorderSide(color: colors.border),
                    ),
                  ),
                  child: Form(
                    key: _nameFormKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Profile name', style: textTheme.titleMedium),
                        SizedBox(height: spacing.md),
                        TextFormField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          autofillHints: const <String>[AutofillHints.name],
                          decoration: const InputDecoration(
                            labelText: 'Full name',
                          ),
                          validator: (v) {
                            final text = (v ?? '').trim();
                            if (text.isEmpty) return 'Enter your display name.';
                            if (text.length < 2) {
                              return 'Name must be at least 2 characters.';
                            }
                            return null;
                          },
                        ),
                        if (_nameFailure != null) ...<Widget>[
                          SizedBox(height: spacing.sm),
                          _InlineFailureBanner(failure: _nameFailure!),
                        ],
                        SizedBox(height: spacing.md),
                        ElevatedButton.icon(
                          onPressed: _savingName ? null : _saveName,
                          icon: _savingName
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: colors.onPrimary,
                                  ),
                                )
                              : const ExcludeSemantics(
                                  child: Icon(Icons.check_rounded),
                                ),
                          label: Text(_savingName ? 'Saving...' : 'Save name'),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: spacing.lg),
                Container(
                  padding: EdgeInsets.all(spacing.lg),
                  decoration: ShapeDecoration(
                    color: colors.surface,
                    shape: shapes.cardShape(
                      side: BorderSide(color: colors.border),
                    ),
                  ),
                  child: Form(
                    key: _passwordFormKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Change password', style: textTheme.titleMedium),
                        SizedBox(height: spacing.md),
                        TextFormField(
                          controller: _currentPasswordController,
                          obscureText: _obscureCurrent,
                          decoration: InputDecoration(
                            labelText: 'Current password',
                            suffixIcon: IconButton(
                              tooltip: _obscureCurrent
                                  ? 'Show password'
                                  : 'Hide password',
                              onPressed: () => setState(
                                () => _obscureCurrent = !_obscureCurrent,
                              ),
                              icon: ExcludeSemantics(
                                child: Icon(
                                  _obscureCurrent
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                          ),
                          validator: (v) => (v == null || v.isEmpty)
                              ? 'Enter your current password.'
                              : null,
                        ),
                        SizedBox(height: spacing.md),
                        TextFormField(
                          controller: _newPasswordController,
                          obscureText: _obscureNew,
                          decoration: InputDecoration(
                            labelText: 'New password',
                            suffixIcon: IconButton(
                              tooltip: _obscureNew
                                  ? 'Show password'
                                  : 'Hide password',
                              onPressed: () =>
                                  setState(() => _obscureNew = !_obscureNew),
                              icon: ExcludeSemantics(
                                child: Icon(
                                  _obscureNew
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return 'Enter a new password.';
                            }
                            if (v.length < 8) {
                              return 'Use at least 8 characters.';
                            }
                            return null;
                          },
                        ),
                        SizedBox(height: spacing.md),
                        TextFormField(
                          controller: _confirmPasswordController,
                          obscureText: _obscureNew,
                          decoration: const InputDecoration(
                            labelText: 'Confirm new password',
                          ),
                          validator: (v) => v != _newPasswordController.text
                              ? 'Passwords do not match.'
                              : null,
                        ),
                        if (_passwordFailure != null) ...<Widget>[
                          SizedBox(height: spacing.sm),
                          _InlineFailureBanner(failure: _passwordFailure!),
                        ],
                        SizedBox(height: spacing.md),
                        ElevatedButton.icon(
                          onPressed: _savingPassword ? null : _changePassword,
                          icon: _savingPassword
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: colors.onPrimary,
                                  ),
                                )
                              : const ExcludeSemantics(
                                  child: Icon(Icons.lock_outline_rounded),
                                ),
                          label: Text(
                            _savingPassword ? 'Updating...' : 'Update password',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: spacing.lg),
                _SessionsCard(
                  loading: _loadingSessions,
                  failure: _sessionsFailure,
                  sessions: _sessions,
                  currentSessionId: _currentSessionId,
                  revokingId: _revokingId,
                  onRefresh: () {
                    fireHaptic(context, ref, (h) => h.select);
                    unawaited(_loadSessions());
                  },
                  onRevoke: _revokeSession,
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

class _SessionItem {
  const _SessionItem({
    required this.id,
    required this.deviceName,
    required this.isCurrent,
    this.lastUsedAt,
  });

  final String id;
  final String deviceName;
  final bool isCurrent;
  final DateTime? lastUsedAt;

  factory _SessionItem.fromJson(
    Map<String, dynamic> json, {
    String? currentSessionId,
  }) {
    final id = (json['id'] ?? '').toString();
    final device = (json['deviceName'] ??
            json['device'] ??
            json['userAgent'] ??
            'Unknown device')
        .toString()
        .trim();
    final rawDate = (json['lastUsedAt'] ??
            json['lastActiveAt'] ??
            json['updatedAt'] ??
            json['createdAt'])
        ?.toString();
    final flaggedCurrent = json['isCurrent'] == true;
    return _SessionItem(
      id: id,
      deviceName: device.isEmpty ? 'Unknown device' : device,
      isCurrent: flaggedCurrent ||
          (currentSessionId != null &&
              currentSessionId.isNotEmpty &&
              id == currentSessionId),
      lastUsedAt: rawDate == null ? null : DateTime.tryParse(rawDate),
    );
  }
}

class _SessionsCard extends StatelessWidget {
  const _SessionsCard({
    required this.loading,
    required this.failure,
    required this.sessions,
    required this.currentSessionId,
    required this.revokingId,
    required this.onRefresh,
    required this.onRevoke,
  });

  final bool loading;
  final Failure? failure;
  final List<_SessionItem> sessions;
  final String? currentSessionId;
  final String? revokingId;
  final VoidCallback onRefresh;
  final ValueChanged<_SessionItem> onRevoke;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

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
              Text('Active devices', style: textTheme.titleMedium),
              TextButton.icon(
                onPressed: loading ? null : onRefresh,
                icon: const ExcludeSemantics(
                  child: Icon(Icons.refresh_rounded, size: 18),
                ),
                label: const Text('Refresh'),
              ),
            ],
          ),
          SizedBox(height: spacing.sm),
          if (loading && sessions.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: spacing.md),
              child: const Center(child: CircularProgressIndicator()),
            )
          else if (failure != null) ...<Widget>[
            _InlineFailureBanner(failure: failure!),
            SizedBox(height: spacing.sm),
            OutlinedButton.icon(
              onPressed: onRefresh,
              icon: const ExcludeSemantics(child: Icon(Icons.refresh_rounded)),
              label: const Text('Retry'),
            ),
          ] else if (sessions.isEmpty)
            Text('No active sessions reported.', style: textTheme.bodySmall)
          else
            for (var i = 0; i < sessions.length; i++) ...<Widget>[
              if (i > 0) Divider(height: spacing.lg, color: colors.border),
              _SessionTile(
                session: sessions[i],
                revoking: revokingId == sessions[i].id,
                onRevoke: () => onRevoke(sessions[i]),
              ),
            ],
        ],
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({
    required this.session,
    required this.revoking,
    required this.onRevoke,
  });

  final _SessionItem session;
  final bool revoking;
  final VoidCallback onRevoke;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    final lastUsed = session.lastUsedAt == null
        ? 'Last used time unavailable'
        : 'Last used ${DateFormat('MMM d, y · h:mm a').format(session.lastUsedAt!.toLocal())}';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 40,
          height: 40,
          decoration: ShapeDecoration(
            color: session.isCurrent ? colors.primarySoft : colors.surfaceMuted,
            shape: shapes.pillShape(),
          ),
          child: ExcludeSemantics(
            child: Icon(
              Icons.devices_rounded,
              size: 20,
              color: session.isCurrent ? colors.primary : colors.inkSecondary,
            ),
          ),
        ),
        SizedBox(width: spacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Wrap(
                spacing: spacing.sm,
                runSpacing: spacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(session.deviceName, style: textTheme.titleSmall),
                  if (session.isCurrent)
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: spacing.sm,
                        vertical: spacing.xs / 2,
                      ),
                      decoration: ShapeDecoration(
                        color: colors.statusSyncedSoft,
                        shape: shapes.pillShape(
                          side: BorderSide(color: colors.statusSynced),
                        ),
                      ),
                      child: Text(
                        'Current device',
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.statusSynced,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: spacing.xs / 2),
              Text(
                lastUsed,
                style: textTheme.bodySmall?.copyWith(
                  fontFeatures: AppTypography.tabularFigures,
                ),
              ),
            ],
          ),
        ),
        if (!session.isCurrent) ...<Widget>[
          SizedBox(width: spacing.sm),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: colors.statusError),
            onPressed: revoking ? null : onRevoke,
            child: revoking
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colors.statusError,
                    ),
                  )
                : const Text('Revoke'),
          ),
        ],
      ],
    );
  }
}

class _InlineFailureBanner extends StatelessWidget {
  const _InlineFailureBanner({required this.failure});

  final Failure failure;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    final fieldDetails = failure.fieldErrors.entries
        .map((e) => '${e.key}: ${e.value}')
        .join('\n');

    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(spacing.md),
        decoration: ShapeDecoration(
          color: colors.statusErrorSoft,
          shape: shapes.controlShape(
            side: BorderSide(color: colors.statusError),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              failure.message,
              style: textTheme.bodySmall?.copyWith(
                color: colors.statusError,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (fieldDetails.isNotEmpty) ...<Widget>[
              SizedBox(height: spacing.xs),
              Text(
                fieldDetails,
                style: textTheme.bodySmall?.copyWith(color: colors.statusError),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
