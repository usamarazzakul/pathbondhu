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
    required this.shadowTint,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.primary,
    required this.primaryPressed,
    required this.primarySoft,
    required this.onPrimary,
    required this.heroSurface,
    required this.onHero,
    required this.onHeroMuted,
    required this.accent,
    required this.accentSoft,
    required this.dockSurface,
    required this.statusSynced,
    required this.statusSyncedSoft,
    required this.statusPending,
    required this.statusPendingSoft,
    required this.statusOffline,
    required this.statusOfflineSoft,
    required this.statusError,
    required this.statusErrorSoft,
    required this.washTeal,
    required this.washIndigo,
    required this.washSage,
    required this.washSand,
    required this.washRose,
  });

  final Color canvas, surface, surfaceMuted, border, shadowTint;
  final Color inkPrimary, inkSecondary;
  final Color primary, primaryPressed, primarySoft, onPrimary;
  final Color heroSurface, onHero, onHeroMuted;
  final Color accent, accentSoft, dockSurface;
  final Color statusSynced, statusSyncedSoft;
  final Color statusPending, statusPendingSoft;
  final Color statusOffline, statusOfflineSoft;
  final Color statusError, statusErrorSoft;
  final Color washTeal, washIndigo, washSage, washSand, washRose;

  /// Picks a stable subtle category banner tint with zero raw literals in UI.
  Color washForCategory(String category) {
    final palette = <Color>[washTeal, washIndigo, washSage, washSand, washRose];
    var hash = 0;
    for (final code in category.toLowerCase().codeUnits) {
      hash = (hash * 31 + code) & 0x7fffffff;
    }
    return palette[hash % palette.length];
  }

  static const AppColors light = AppColors(
    canvas: ThemePrimitives.neutral97,
    surface: ThemePrimitives.neutral100,
    surfaceMuted: ThemePrimitives.neutral93,
    border: ThemePrimitives.neutral87,
    shadowTint: ThemePrimitives.neutralShadow,
    inkPrimary: ThemePrimitives.neutral12,
    inkSecondary: ThemePrimitives.neutral39,
    primary: ThemePrimitives.teal28,
    primaryPressed: ThemePrimitives.teal22,
    primarySoft: ThemePrimitives.teal92,
    onPrimary: ThemePrimitives.neutral100,
    heroSurface: ThemePrimitives.teal17,
    onHero: ThemePrimitives.neutral100,
    onHeroMuted: ThemePrimitives.teal84,
    accent: ThemePrimitives.amber42,
    accentSoft: ThemePrimitives.amber93,
    dockSurface: ThemePrimitives.neutral100,
    statusSynced: ThemePrimitives.green30,
    statusSyncedSoft: ThemePrimitives.green92,
    statusPending: ThemePrimitives.amber38,
    statusPendingSoft: ThemePrimitives.amber93,
    statusOffline: ThemePrimitives.neutral39,
    statusOfflineSoft: ThemePrimitives.neutral93,
    statusError: ThemePrimitives.red34,
    statusErrorSoft: ThemePrimitives.red93,
    washTeal: ThemePrimitives.teal92,
    washIndigo: ThemePrimitives.indigo94,
    washSage: ThemePrimitives.sage93,
    washSand: ThemePrimitives.sand94,
    washRose: ThemePrimitives.rose94,
  );

  static const AppColors dark = AppColors(
    canvas: ThemePrimitives.slate08,
    surface: ThemePrimitives.slate13,
    surfaceMuted: ThemePrimitives.slate19,
    border: ThemePrimitives.slate29,
    shadowTint: ThemePrimitives.slateShadow,
    inkPrimary: ThemePrimitives.slate94,
    inkSecondary: ThemePrimitives.slate72,
    primary: ThemePrimitives.teal68,
    primaryPressed: ThemePrimitives.teal92,
    primarySoft: ThemePrimitives.teal18,
    onPrimary: ThemePrimitives.slate08,
    heroSurface: ThemePrimitives.teal18,
    onHero: ThemePrimitives.slate94,
    onHeroMuted: ThemePrimitives.slate72,
    accent: ThemePrimitives.amber74,
    accentSoft: ThemePrimitives.amber20,
    dockSurface: ThemePrimitives.slate16,
    statusSynced: ThemePrimitives.green72,
    statusSyncedSoft: ThemePrimitives.green19,
    statusPending: ThemePrimitives.amber74,
    statusPendingSoft: ThemePrimitives.amber20,
    statusOffline: ThemePrimitives.slate72,
    statusOfflineSoft: ThemePrimitives.slate19,
    statusError: ThemePrimitives.red74,
    statusErrorSoft: ThemePrimitives.red20,
    washTeal: ThemePrimitives.teal18,
    washIndigo: ThemePrimitives.indigo22,
    washSage: ThemePrimitives.sage21,
    washSand: ThemePrimitives.sand22,
    washRose: ThemePrimitives.rose22,
  );

  static AppColors of(BuildContext context) {
    final ext = Theme.of(context).extension<AppColors>();
    assert(ext != null, 'AppColors missing. Build ThemeData via AppTheme.');
    return ext!;
  }

  @override
  AppColors copyWith({Color? canvas, Color? surface, Color? primary}) =>
      AppColors(
        canvas: canvas ?? this.canvas,
        surface: surface ?? this.surface,
        surfaceMuted: surfaceMuted, border: border, shadowTint: shadowTint,
        inkPrimary: inkPrimary, inkSecondary: inkSecondary,
        primary: primary ?? this.primary,
        primaryPressed: primaryPressed, primarySoft: primarySoft,
        onPrimary: onPrimary, heroSurface: heroSurface, onHero: onHero,
        onHeroMuted: onHeroMuted, accent: accent, accentSoft: accentSoft,
        dockSurface: dockSurface,
        statusSynced: statusSynced, statusSyncedSoft: statusSyncedSoft,
        statusPending: statusPending, statusPendingSoft: statusPendingSoft,
        statusOffline: statusOffline, statusOfflineSoft: statusOfflineSoft,
        statusError: statusError, statusErrorSoft: statusErrorSoft,
        washTeal: washTeal, washIndigo: washIndigo, washSage: washSage,
        washSand: washSand, washRose: washRose,
      );

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color m(Color a, Color b) => Color.lerp(a, b, t) ?? a;
    return AppColors(
      canvas: m(canvas, other.canvas), surface: m(surface, other.surface),
      surfaceMuted: m(surfaceMuted, other.surfaceMuted),
      border: m(border, other.border), shadowTint: m(shadowTint, other.shadowTint),
      inkPrimary: m(inkPrimary, other.inkPrimary),
      inkSecondary: m(inkSecondary, other.inkSecondary),
      primary: m(primary, other.primary),
      primaryPressed: m(primaryPressed, other.primaryPressed),
      primarySoft: m(primarySoft, other.primarySoft),
      onPrimary: m(onPrimary, other.onPrimary),
      heroSurface: m(heroSurface, other.heroSurface),
      onHero: m(onHero, other.onHero),
      onHeroMuted: m(onHeroMuted, other.onHeroMuted),
      accent: m(accent, other.accent), accentSoft: m(accentSoft, other.accentSoft),
      dockSurface: m(dockSurface, other.dockSurface),
      statusSynced: m(statusSynced, other.statusSynced),
      statusSyncedSoft: m(statusSyncedSoft, other.statusSyncedSoft),
      statusPending: m(statusPending, other.statusPending),
      statusPendingSoft: m(statusPendingSoft, other.statusPendingSoft),
      statusOffline: m(statusOffline, other.statusOffline),
      statusOfflineSoft: m(statusOfflineSoft, other.statusOfflineSoft),
      statusError: m(statusError, other.statusError),
      statusErrorSoft: m(statusErrorSoft, other.statusErrorSoft),
      washTeal: m(washTeal, other.washTeal), washIndigo: m(washIndigo, other.washIndigo),
      washSage: m(washSage, other.washSage), washSand: m(washSand, other.washSand),
      washRose: m(washRose, other.washRose),
    );
  }
}
