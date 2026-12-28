import 'package:flutter/material.dart';

import 'primitives.dart';

/// Tier-2 semantic color slots consumed by widgets via `AppColors.of(context)`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.canvas,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.primary,
    required this.primaryPressed,
    required this.primarySoft,
    required this.onPrimary,
    required this.accent,
    required this.statusSynced,
    required this.statusSyncedSoft,
    required this.statusPending,
    required this.statusPendingSoft,
    required this.statusOffline,
    required this.statusOfflineSoft,
    required this.statusError,
    required this.statusErrorSoft,
  });

  final Color canvas, surface, surfaceMuted, border;
  final Color inkPrimary, inkSecondary;
  final Color primary, primaryPressed, primarySoft, onPrimary, accent;
  final Color statusSynced, statusSyncedSoft;
  final Color statusPending, statusPendingSoft;
  final Color statusOffline, statusOfflineSoft;
  final Color statusError, statusErrorSoft;

  static const AppColors light = AppColors(
    canvas: ThemePrimitives.neutral97,
    surface: ThemePrimitives.neutral100,
    surfaceMuted: ThemePrimitives.neutral93,
    border: ThemePrimitives.neutral87,
    inkPrimary: ThemePrimitives.neutral12,
    inkSecondary: ThemePrimitives.neutral39,
    primary: ThemePrimitives.teal28,
    primaryPressed: ThemePrimitives.teal22,
    primarySoft: ThemePrimitives.teal92,
    onPrimary: ThemePrimitives.neutral100,
    accent: ThemePrimitives.amber42,
    statusSynced: ThemePrimitives.green30,
    statusSyncedSoft: ThemePrimitives.green92,
    statusPending: ThemePrimitives.amber38,
    statusPendingSoft: ThemePrimitives.amber93,
    statusOffline: ThemePrimitives.neutral39,
    statusOfflineSoft: ThemePrimitives.neutral93,
    statusError: ThemePrimitives.red34,
    statusErrorSoft: ThemePrimitives.red93,
  );

  static const AppColors dark = AppColors(
    canvas: ThemePrimitives.slate08,
    surface: ThemePrimitives.slate13,
    surfaceMuted: ThemePrimitives.slate19,
    border: ThemePrimitives.slate29,
    inkPrimary: ThemePrimitives.slate94,
    inkSecondary: ThemePrimitives.slate72,
    primary: ThemePrimitives.teal68,
    primaryPressed: ThemePrimitives.teal92,
    primarySoft: ThemePrimitives.teal18,
    onPrimary: ThemePrimitives.slate08,
    accent: ThemePrimitives.amber74,
    statusSynced: ThemePrimitives.green72,
    statusSyncedSoft: ThemePrimitives.green19,
    statusPending: ThemePrimitives.amber74,
    statusPendingSoft: ThemePrimitives.amber20,
    statusOffline: ThemePrimitives.slate72,
    statusOfflineSoft: ThemePrimitives.slate19,
    statusError: ThemePrimitives.red74,
    statusErrorSoft: ThemePrimitives.red20,
  );

  static AppColors of(BuildContext context) {
    final ext = Theme.of(context).extension<AppColors>();
    assert(ext != null, 'AppColors missing. Build ThemeData via AppTheme.');
    return ext!;
  }

  @override
  AppColors copyWith({
    Color? canvas, Color? surface, Color? surfaceMuted, Color? border,
    Color? inkPrimary, Color? inkSecondary,
    Color? primary, Color? primaryPressed, Color? primarySoft, Color? onPrimary,
    Color? accent,
    Color? statusSynced, Color? statusSyncedSoft,
    Color? statusPending, Color? statusPendingSoft,
    Color? statusOffline, Color? statusOfflineSoft,
    Color? statusError, Color? statusErrorSoft,
  }) => AppColors(
    canvas: canvas ?? this.canvas,
    surface: surface ?? this.surface,
    surfaceMuted: surfaceMuted ?? this.surfaceMuted,
    border: border ?? this.border,
    inkPrimary: inkPrimary ?? this.inkPrimary,
    inkSecondary: inkSecondary ?? this.inkSecondary,
    primary: primary ?? this.primary,
    primaryPressed: primaryPressed ?? this.primaryPressed,
    primarySoft: primarySoft ?? this.primarySoft,
    onPrimary: onPrimary ?? this.onPrimary,
    accent: accent ?? this.accent,
    statusSynced: statusSynced ?? this.statusSynced,
    statusSyncedSoft: statusSyncedSoft ?? this.statusSyncedSoft,
    statusPending: statusPending ?? this.statusPending,
    statusPendingSoft: statusPendingSoft ?? this.statusPendingSoft,
    statusOffline: statusOffline ?? this.statusOffline,
    statusOfflineSoft: statusOfflineSoft ?? this.statusOfflineSoft,
    statusError: statusError ?? this.statusError,
    statusErrorSoft: statusErrorSoft ?? this.statusErrorSoft,
  );

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t) ?? a;
    return AppColors(
      canvas: mix(canvas, other.canvas),
      surface: mix(surface, other.surface),
      surfaceMuted: mix(surfaceMuted, other.surfaceMuted),
      border: mix(border, other.border),
      inkPrimary: mix(inkPrimary, other.inkPrimary),
      inkSecondary: mix(inkSecondary, other.inkSecondary),
      primary: mix(primary, other.primary),
      primaryPressed: mix(primaryPressed, other.primaryPressed),
      primarySoft: mix(primarySoft, other.primarySoft),
      onPrimary: mix(onPrimary, other.onPrimary),
      accent: mix(accent, other.accent),
      statusSynced: mix(statusSynced, other.statusSynced),
      statusSyncedSoft: mix(statusSyncedSoft, other.statusSyncedSoft),
      statusPending: mix(statusPending, other.statusPending),
      statusPendingSoft: mix(statusPendingSoft, other.statusPendingSoft),
      statusOffline: mix(statusOffline, other.statusOffline),
      statusOfflineSoft: mix(statusOfflineSoft, other.statusOfflineSoft),
      statusError: mix(statusError, other.statusError),
      statusErrorSoft: mix(statusErrorSoft, other.statusErrorSoft),
    );
  }
}
