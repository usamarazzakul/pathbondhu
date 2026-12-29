import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// Spacing grid (4 dp base) and minimum touch target tokens.
@immutable
class AppSpacing extends ThemeExtension<AppSpacing> {
  const AppSpacing({
    this.xs = 4,
    this.sm = 8,
    this.md = 12,
    this.lg = 16,
    this.xl = 24,
    this.xxl = 32,
    this.touchTarget = 48,
    this.dockHeight = 68,
    this.dockBottomClearance = 96,
  });

  final double xs, sm, md, lg, xl, xxl, touchTarget;
  final double dockHeight, dockBottomClearance;

  static const AppSpacing standard = AppSpacing();

  static AppSpacing of(BuildContext context) {
    final ext = Theme.of(context).extension<AppSpacing>();
    assert(ext != null, 'AppSpacing missing. Build ThemeData via AppTheme.');
    return ext!;
  }

  @override
  AppSpacing copyWith({
    double? xs, double? sm, double? md, double? lg,
    double? xl, double? xxl, double? touchTarget,
    double? dockHeight, double? dockBottomClearance,
  }) => AppSpacing(
    xs: xs ?? this.xs, sm: sm ?? this.sm, md: md ?? this.md,
    lg: lg ?? this.lg, xl: xl ?? this.xl, xxl: xxl ?? this.xxl,
    touchTarget: touchTarget ?? this.touchTarget,
    dockHeight: dockHeight ?? this.dockHeight,
    dockBottomClearance: dockBottomClearance ?? this.dockBottomClearance,
  );

  @override
  AppSpacing lerp(ThemeExtension<AppSpacing>? other, double t) {
    if (other is! AppSpacing) return this;
    double l(double a, double b) => lerpDouble(a, b, t) ?? a;
    return AppSpacing(
      xs: l(xs, other.xs), sm: l(sm, other.sm), md: l(md, other.md),
      lg: l(lg, other.lg), xl: l(xl, other.xl), xxl: l(xxl, other.xxl),
      touchTarget: l(touchTarget, other.touchTarget),
      dockHeight: l(dockHeight, other.dockHeight),
      dockBottomClearance: l(dockBottomClearance, other.dockBottomClearance),
    );
  }
}

/// Shape silhouette tokens consumed by cards, hero surfaces, inputs, and chips.
@immutable
class AppShapes extends ThemeExtension<AppShapes> {
  const AppShapes({
    required this.heroRadius,
    required this.cardRadius,
    required this.controlRadius,
    required this.pillRadius,
  });

  final BorderRadius heroRadius, cardRadius, controlRadius, pillRadius;

  static final AppShapes standard = AppShapes(
    heroRadius: BorderRadius.circular(24),
    cardRadius: BorderRadius.circular(18),
    controlRadius: BorderRadius.circular(14),
    pillRadius: BorderRadius.circular(999),
  );

  static AppShapes of(BuildContext context) {
    final ext = Theme.of(context).extension<AppShapes>();
    assert(ext != null, 'AppShapes missing. Build ThemeData via AppTheme.');
    return ext!;
  }

  RoundedRectangleBorder heroShape({BorderSide side = BorderSide.none}) =>
      RoundedRectangleBorder(borderRadius: heroRadius, side: side);
  RoundedRectangleBorder cardShape({BorderSide side = BorderSide.none}) =>
      RoundedRectangleBorder(borderRadius: cardRadius, side: side);
  RoundedRectangleBorder controlShape({BorderSide side = BorderSide.none}) =>
      RoundedRectangleBorder(borderRadius: controlRadius, side: side);
  RoundedRectangleBorder pillShape({BorderSide side = BorderSide.none}) =>
      RoundedRectangleBorder(borderRadius: pillRadius, side: side);

  @override
  AppShapes copyWith({
    BorderRadius? heroRadius, BorderRadius? cardRadius,
    BorderRadius? controlRadius, BorderRadius? pillRadius,
  }) => AppShapes(
    heroRadius: heroRadius ?? this.heroRadius,
    cardRadius: cardRadius ?? this.cardRadius,
    controlRadius: controlRadius ?? this.controlRadius,
    pillRadius: pillRadius ?? this.pillRadius,
  );

  @override
  AppShapes lerp(ThemeExtension<AppShapes>? other, double t) {
    if (other is! AppShapes) return this;
    BorderRadius r(BorderRadius a, BorderRadius b) =>
        BorderRadius.lerp(a, b, t) ?? a;
    return AppShapes(
      heroRadius: r(heroRadius, other.heroRadius),
      cardRadius: r(cardRadius, other.cardRadius),
      controlRadius: r(controlRadius, other.controlRadius),
      pillRadius: r(pillRadius, other.pillRadius),
    );
  }
}
