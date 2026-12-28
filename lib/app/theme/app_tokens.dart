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
  });

  final double xs, sm, md, lg, xl, xxl, touchTarget;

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
  }) => AppSpacing(
    xs: xs ?? this.xs,
    sm: sm ?? this.sm,
    md: md ?? this.md,
    lg: lg ?? this.lg,
    xl: xl ?? this.xl,
    xxl: xxl ?? this.xxl,
    touchTarget: touchTarget ?? this.touchTarget,
  );

  @override
  AppSpacing lerp(ThemeExtension<AppSpacing>? other, double t) {
    if (other is! AppSpacing) return this;
    return AppSpacing(
      xs: lerpDouble(xs, other.xs, t) ?? xs,
      sm: lerpDouble(sm, other.sm, t) ?? sm,
      md: lerpDouble(md, other.md, t) ?? md,
      lg: lerpDouble(lg, other.lg, t) ?? lg,
      xl: lerpDouble(xl, other.xl, t) ?? xl,
      xxl: lerpDouble(xxl, other.xxl, t) ?? xxl,
      touchTarget: lerpDouble(touchTarget, other.touchTarget, t) ?? touchTarget,
    );
  }
}

/// Shape silhouette tokens consumed by cards, inputs, buttons, and chips.
@immutable
class AppShapes extends ThemeExtension<AppShapes> {
  const AppShapes({
    required this.cardRadius,
    required this.controlRadius,
    required this.pillRadius,
  });

  final BorderRadius cardRadius, controlRadius, pillRadius;

  static final AppShapes standard = AppShapes(
    cardRadius: BorderRadius.circular(16),
    controlRadius: BorderRadius.circular(12),
    pillRadius: BorderRadius.circular(999),
  );

  static AppShapes of(BuildContext context) {
    final ext = Theme.of(context).extension<AppShapes>();
    assert(ext != null, 'AppShapes missing. Build ThemeData via AppTheme.');
    return ext!;
  }

  RoundedRectangleBorder cardShape({BorderSide side = BorderSide.none}) =>
      RoundedRectangleBorder(borderRadius: cardRadius, side: side);
  RoundedRectangleBorder controlShape({BorderSide side = BorderSide.none}) =>
      RoundedRectangleBorder(borderRadius: controlRadius, side: side);
  RoundedRectangleBorder pillShape({BorderSide side = BorderSide.none}) =>
      RoundedRectangleBorder(borderRadius: pillRadius, side: side);

  @override
  AppShapes copyWith({
    BorderRadius? cardRadius, BorderRadius? controlRadius, BorderRadius? pillRadius,
  }) => AppShapes(
    cardRadius: cardRadius ?? this.cardRadius,
    controlRadius: controlRadius ?? this.controlRadius,
    pillRadius: pillRadius ?? this.pillRadius,
  );

  @override
  AppShapes lerp(ThemeExtension<AppShapes>? other, double t) {
    if (other is! AppShapes) return this;
    return AppShapes(
      cardRadius: BorderRadius.lerp(cardRadius, other.cardRadius, t) ?? cardRadius,
      controlRadius:
          BorderRadius.lerp(controlRadius, other.controlRadius, t) ?? controlRadius,
      pillRadius: BorderRadius.lerp(pillRadius, other.pillRadius, t) ?? pillRadius,
    );
  }
}
