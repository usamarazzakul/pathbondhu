import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/app_strings.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_motion.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../core/network/connectivity_service.dart';
import '../../domain/entities/progress.dart';
import '../shared/study_top_bar.dart';
import '../state/app_providers.dart';
import '../state/auth_notifier.dart';
import '../state/courses_notifier.dart';
import '../state/preferences_notifier.dart';

/// Explicit tri-state outcome for confirmation dialogs (`null` = dismissed).
sealed class ConfirmOutcome {
  const ConfirmOutcome();
}

final class ConfirmAccepted extends ConfirmOutcome {
  const ConfirmAccepted();
}

final class ConfirmDeclined extends ConfirmOutcome {
  const ConfirmDeclined();
}

final class ConfirmDismissed extends ConfirmOutcome {
  const ConfirmDismissed();
}

/// Non-dismissible confirmation dialog returning an explicit [ConfirmOutcome].
Future<ConfirmOutcome> showStudyConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  bool destructive = false,
}) async {
  final colors = AppColors.of(context);
  final result = await showDialog<ConfirmOutcome>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: <Widget>[
        TextButton(
          onPressed: () =>
              Navigator.of(dialogContext).pop(const ConfirmDeclined()),
          child: Text(cancelLabel),
        ),
        ElevatedButton(
          style: destructive
              ? ElevatedButton.styleFrom(
                  backgroundColor: colors.statusError,
                  foregroundColor: colors.onPrimary,
                )
              : null,
          onPressed: () =>
              Navigator.of(dialogContext).pop(const ConfirmAccepted()),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? const ConfirmDismissed();
}

/// Account hub, theme & haptics preferences, library links, and sync preview.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _syncing = false;

  Future<void> _handleSyncNow() async {
    if (_syncing) return;
    fireHaptic(context, ref, (h) => h.commit);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _syncing = true);
    await ref.read(syncControllerProvider.notifier).syncNow();
    if (!mounted) return;
    setState(() => _syncing = false);
    final diag = ref.read(syncControllerProvider);
    final summary = diag.lastError != null && diag.lastError!.isNotEmpty
        ? diag.lastError!
        : !diag.isOnline
            ? 'Offline — ${diag.pendingCount} update(s) saved locally.'
            : diag.pendingCount > 0
                ? 'Sync finished — ${diag.pendingCount} update(s) still waiting.'
                : 'All synced! ${diag.cachedEntityCount} record(s) cached.';
    fireHaptic(
      context,
      ref,
      (h) => diag.lastError != null ? h.reject : h.success,
    );
    messenger.showSnackBar(SnackBar(content: Text(summary)));
  }

  Future<void> _confirmSignOut() async {
    fireHaptic(context, ref, (h) => h.select);
    final outcome = await showStudyConfirmDialog(
      context: context,
      title: 'Sign out and clear local data?',
      message:
          'Any unsynced offline changes on this device will be removed.',
      confirmLabel: 'Sign out',
      destructive: true,
    );
    if (!mounted) return;
    switch (outcome) {
      case ConfirmAccepted():
        fireHaptic(context, ref, (h) => h.commit);
        await ref.read(authProvider.notifier).logout();
      case ConfirmDeclined():
      case ConfirmDismissed():
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider.select((s) => s.value));
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);
    final s = ref.watch(stringsProvider);
    final hapticsEnabled = ref.watch(hapticsEnabledProvider);
    final online = ref.watch(isOnlineProvider).value ?? true;
    final pending = ref.watch(pendingSyncCountProvider).value ?? 0;
    final diag = ref.watch(syncControllerProvider);
    final spacing = AppSpacing.of(context);
    final colors = AppColors.of(context);

    return Column(
      children: <Widget>[
        MediaQuery.removePadding(
          context: context,
          removeTop: !online,
          child: StudyTopBar(
            title: s.profileTitle,
            subtitle: s.profileSubtitle,
            showBack: false,
          ),
        ),
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  spacing.lg,
                  spacing.lg,
                  spacing.lg,
                  spacing.dockBottomClearance + spacing.lg,
                ),
                children: <Widget>[
                  _IdentityCard(
                    name: user?.name,
                    email: user?.email,
                    role: user?.role,
                    onEdit: () {
                      fireHaptic(context, ref, (h) => h.select);
                      unawaited(context.push('/account'));
                    },
                  ),
                  SizedBox(height: spacing.lg),
                  _AppearanceCard(
                    themeMode: themeMode,
                    locale: locale,
                    strings: s,
                    hapticsEnabled: hapticsEnabled,
                    onThemeChanged: (mode) {
                      fireHaptic(context, ref, (h) => h.select);
                      ref.read(themeModeProvider.notifier).setMode(mode);
                    },
                    onLocaleChanged: (next) {
                      fireHaptic(context, ref, (h) => h.select);
                      setAppLocale(ref, next);
                    },
                    onHapticsChanged: (enabled) {
                      ref
                          .read(hapticsEnabledProvider.notifier)
                          .setEnabled(enabled);
                      if (enabled) fireHaptic(context, ref, (h) => h.select);
                    },
                  ),
                  SizedBox(height: spacing.lg),
                  _LibraryLinksCard(
                    strings: s,
                    onNavigate: (route) {
                      fireHaptic(context, ref, (h) => h.select);
                      unawaited(context.push(route));
                    },
                  ),
                  SizedBox(height: spacing.lg),
                  _SyncPreviewCard(
                    strings: s,
                    online: online,
                    pending: pending,
                    cachedCount: diag.cachedEntityCount,
                    badgeState: diag.badgeState,
                    syncing: _syncing,
                    onOpenDiagnostics: () {
                      fireHaptic(context, ref, (h) => h.select);
                      unawaited(context.push('/sync-diagnostics'));
                    },
                    onSyncNow: _handleSyncNow,
                  ),
                  SizedBox(height: spacing.xl),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.statusError,
                      side: BorderSide(color: colors.statusError),
                      minimumSize: Size(double.infinity, spacing.touchTarget),
                    ),
                    onPressed: _confirmSignOut,
                    icon: const ExcludeSemantics(
                      child: Icon(Icons.logout_rounded),
                    ),
                    label: Text(s.signOut),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({
    required this.name,
    required this.email,
    required this.role,
    required this.onEdit,
  });

  final String? name;
  final String? email;
  final String? role;
  final VoidCallback onEdit;

  String get _initials {
    final trimmed = (name ?? '').trim();
    if (trimmed.isNotEmpty) {
      final parts = trimmed
          .split(RegExp(r'\s+'))
          .where((p) => p.isNotEmpty)
          .toList(growable: false);
      if (parts.length >= 2) {
        return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
      }
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    final mail = (email ?? '').trim();
    return mail.isNotEmpty ? mail[0].toUpperCase() : 'S';
  }

  String get _roleText {
    final raw = (role ?? '').trim();
    if (raw.isEmpty) return 'Student';
    return '${raw[0].toUpperCase()}${raw.substring(1).toLowerCase()}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;
    final displayName = (name ?? '').trim().isEmpty ? 'Student' : name!.trim();

    return Container(
      padding: EdgeInsets.all(spacing.lg),
      decoration: ShapeDecoration(
        color: colors.surface,
        shape: shapes.cardShape(),
      ),
      child: Row(
        children: <Widget>[
          Semantics(
            label: 'Avatar for $displayName',
            child: Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: colors.heroSurface,
                shape: shapes.pillShape(),
              ),
              child: Text(
                _initials,
                style: textTheme.titleLarge?.copyWith(color: colors.onHero),
              ),
            ),
          ),
          SizedBox(width: spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(displayName, style: textTheme.titleLarge),
                if (email != null && email!.isNotEmpty) ...<Widget>[
                  SizedBox(height: spacing.xs / 2),
                  Text(email!, style: textTheme.bodySmall),
                ],
                SizedBox(height: spacing.sm),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: spacing.sm + 2,
                    vertical: spacing.xs,
                  ),
                  decoration: ShapeDecoration(
                    color: colors.primarySoft,
                    shape: shapes.pillShape(),
                  ),
                  child: Text(
                    _roleText,
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: spacing.sm),
          StudyCircleIconButton(
            icon: Icons.edit_outlined,
            tooltip: 'Edit account',
            onPressed: onEdit,
          ),
        ],
      ),
    );
  }
}

class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard({
    required this.themeMode,
    required this.locale,
    required this.strings,
    required this.hapticsEnabled,
    required this.onThemeChanged,
    required this.onLocaleChanged,
    required this.onHapticsChanged,
  });

  final ThemeMode themeMode;
  final AppLocale locale;
  final AppStrings strings;
  final bool hapticsEnabled;
  final ValueChanged<ThemeMode> onThemeChanged;
  final ValueChanged<AppLocale> onLocaleChanged;
  final ValueChanged<bool> onHapticsChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final motion = AppMotion.of(context);
    final textTheme = Theme.of(context).textTheme;
    final animDuration = AppMotion.resolve(context, motion.fast);

    final options = <({ThemeMode mode, String label, IconData icon})>[
      (mode: ThemeMode.light, label: strings.themeLight, icon: Icons.light_mode_outlined),
      (mode: ThemeMode.dark, label: strings.themeDark, icon: Icons.dark_mode_outlined),
      (
        mode: ThemeMode.system,
        label: strings.themeSystem,
        icon: Icons.settings_brightness_outlined,
      ),
    ];

    return Container(
      decoration: ShapeDecoration(
        color: colors.surface,
        shape: shapes.cardShape(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: EdgeInsets.fromLTRB(
              spacing.lg,
              spacing.lg,
              spacing.lg,
              spacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(strings.appearanceTitle, style: textTheme.titleMedium),
                SizedBox(height: spacing.md),
                Container(
                  padding: EdgeInsets.all(spacing.xs),
                  decoration: ShapeDecoration(
                    color: colors.surfaceMuted,
                    shape: shapes.controlShape(),
                  ),
                  child: Row(
                    children: <Widget>[
                      for (final opt in options)
                        Expanded(
                          child: Semantics(
                            button: true,
                            selected: opt.mode == themeMode,
                            label: '${opt.label} theme',
                            child: InkWell(
                              onTap: () => onThemeChanged(opt.mode),
                              customBorder: shapes.controlShape(),
                              child: AnimatedContainer(
                                duration: animDuration,
                                curve: motion.enterCurve,
                                constraints: BoxConstraints(
                                  minHeight: spacing.touchTarget,
                                ),
                                padding: EdgeInsets.symmetric(
                                  horizontal: spacing.xs,
                                  vertical: spacing.sm,
                                ),
                                decoration: ShapeDecoration(
                                  color: opt.mode == themeMode
                                      ? colors.surface
                                      : colors.surfaceMuted,
                                  shape: shapes.controlShape(
                                    side: opt.mode == themeMode
                                        ? BorderSide(color: colors.border)
                                        : BorderSide.none,
                                  ),
                                ),
                                child: Wrap(
                                  alignment: WrapAlignment.center,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: spacing.xs,
                                  runSpacing: spacing.xs / 2,
                                  children: <Widget>[
                                    ExcludeSemantics(
                                      child: Icon(
                                        opt.icon,
                                        size: 16,
                                        color: opt.mode == themeMode
                                            ? colors.primary
                                            : colors.inkSecondary,
                                      ),
                                    ),
                                    Text(
                                      opt.label,
                                      style: textTheme.labelMedium?.copyWith(
                                        color: opt.mode == themeMode
                                            ? colors.primary
                                            : colors.inkSecondary,
                                        fontWeight: opt.mode == themeMode
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox(height: spacing.md),
                Text(strings.languageLabel, style: textTheme.labelLarge),
                SizedBox(height: spacing.xs),
                Container(
                  padding: EdgeInsets.all(spacing.xs),
                  decoration: ShapeDecoration(
                    color: colors.surfaceMuted,
                    shape: shapes.controlShape(),
                  ),
                  child: Row(
                    children: <Widget>[
                      for (final lang in const <(AppLocale, String)>[
                        (AppLocale.en, 'English'),
                        (AppLocale.bn, 'বাংলা'),
                      ])
                        Expanded(
                          child: Semantics(
                            button: true,
                            selected: lang.$1 == locale,
                            label: lang.$2,
                            child: InkWell(
                              onTap: () => onLocaleChanged(lang.$1),
                              customBorder: shapes.controlShape(),
                              child: AnimatedContainer(
                                duration: animDuration,
                                curve: motion.enterCurve,
                                constraints: BoxConstraints(
                                  minHeight: spacing.touchTarget,
                                ),
                                alignment: Alignment.center,
                                decoration: ShapeDecoration(
                                  color: lang.$1 == locale
                                      ? colors.surface
                                      : colors.surfaceMuted,
                                  shape: shapes.controlShape(),
                                ),
                                child: Text(
                                  lang.$2,
                                  style: textTheme.labelLarge?.copyWith(
                                    color: lang.$1 == locale
                                        ? colors.primary
                                        : colors.inkSecondary,
                                    fontWeight: lang.$1 == locale
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: colors.border),
          SwitchListTile(
            contentPadding: EdgeInsets.symmetric(
              horizontal: spacing.lg,
              vertical: spacing.xs,
            ),
            secondary: ExcludeSemantics(
              child: Icon(Icons.vibration_rounded, color: colors.primary),
            ),
            title: Text(strings.hapticFeedback, style: textTheme.bodyLarge),
            subtitle: Text(
              strings.hapticSubtitle,
              style: textTheme.bodySmall,
            ),
            value: hapticsEnabled,
            onChanged: onHapticsChanged,
          ),
        ],
      ),
    );
  }
}

class _LibraryLinksCard extends StatelessWidget {
  const _LibraryLinksCard({required this.strings, required this.onNavigate});

  final AppStrings strings;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    final links = <({IconData icon, String title, String subtitle, String route})>[
      (
        icon: Icons.bookmark_outline_rounded,
        title: strings.savedBookmarks,
        subtitle: strings.savedBookmarksSub,
        route: '/bookmarks',
      ),
      (
        icon: Icons.sticky_note_2_outlined,
        title: strings.allStudyNotes,
        subtitle: strings.allStudyNotesSub,
        route: '/notes',
      ),
      (
        icon: Icons.notifications_outlined,
        title: strings.notifications,
        subtitle: strings.notificationsSub,
        route: '/notifications',
      ),
      (
        icon: Icons.manage_accounts_outlined,
        title: strings.accountDevices,
        subtitle: strings.accountDevicesSub,
        route: '/account',
      ),
    ];

    return Container(
      decoration: ShapeDecoration(
        color: colors.surface,
        shape: shapes.cardShape(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: EdgeInsets.fromLTRB(
              spacing.lg,
              spacing.lg,
              spacing.lg,
              spacing.sm,
            ),
            child: Text(strings.learningLibrary, style: textTheme.titleMedium),
          ),
          for (var i = 0; i < links.length; i++) ...<Widget>[
            if (i > 0) Divider(height: 1, indent: spacing.lg, color: colors.border),
            ListTile(
              contentPadding: EdgeInsets.symmetric(
                horizontal: spacing.lg,
                vertical: spacing.xs,
              ),
              leading: ExcludeSemantics(
                child: Icon(links[i].icon, color: colors.primary),
              ),
              title: Text(links[i].title, style: textTheme.bodyLarge),
              subtitle: Text(links[i].subtitle, style: textTheme.bodySmall),
              trailing: ExcludeSemantics(
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: colors.inkSecondary,
                ),
              ),
              onTap: () => onNavigate(links[i].route),
            ),
          ],
        ],
      ),
    );
  }
}

class _SyncPreviewCard extends StatelessWidget {
  const _SyncPreviewCard({
    required this.strings,
    required this.online,
    required this.pending,
    required this.cachedCount,
    required this.badgeState,
    required this.syncing,
    required this.onOpenDiagnostics,
    required this.onSyncNow,
  });

  final AppStrings strings;
  final bool online;
  final int pending;
  final int cachedCount;
  final SyncBadgeState badgeState;
  final bool syncing;
  final VoidCallback onOpenDiagnostics;
  final VoidCallback onSyncNow;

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
        shape: shapes.cardShape(),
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
              Text(strings.offlineSync, style: textTheme.titleMedium),
            ],
          ),
          SizedBox(height: spacing.md),
          Wrap(
            spacing: spacing.sm,
            runSpacing: spacing.sm,
            children: <Widget>[
              _MetricPill(
                label: 'Connection',
                value: online ? 'Online' : 'Offline',
              ),
              _MetricPill(label: 'Pending queue', value: '$pending'),
              _MetricPill(label: 'Cached records', value: '$cachedCount'),
            ],
          ),
          SizedBox(height: spacing.md),
          Wrap(
            spacing: spacing.sm,
            runSpacing: spacing.sm,
            children: <Widget>[
              ElevatedButton.icon(
                onPressed: syncing ? null : onSyncNow,
                icon: syncing
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.onPrimary,
                        ),
                      )
                    : const ExcludeSemantics(child: Icon(Icons.sync_rounded)),
                label: Text(syncing ? '...' : strings.syncNow),
              ),
              OutlinedButton.icon(
                onPressed: onOpenDiagnostics,
                icon: const ExcludeSemantics(
                  child: Icon(Icons.monitor_heart_outlined),
                ),
                label: Text(strings.openDiagnostics),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: spacing.md,
        vertical: spacing.sm,
      ),
      decoration: ShapeDecoration(
        color: colors.surfaceMuted,
        shape: shapes.controlShape(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(label, style: textTheme.labelSmall),
          SizedBox(height: spacing.xs / 2),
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
