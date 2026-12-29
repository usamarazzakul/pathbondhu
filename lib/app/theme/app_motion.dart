import 'package:flutter/material.dart';

import 'primitives.dart';

/// Motion tokens with reduced-motion collapsing strictly to `Duration.zero`.
@immutable
class AppMotion extends ThemeExtension<AppMotion> {
  const AppMotion({
    required this.fast,
    required this.normal,
    required this.emphasized,
    required this.splash,
    required this.enterCurve,
    required this.exitCurve,
  });

  final Duration fast;
  final Duration normal;
  final Duration emphasized;
  final Duration splash;
  final Curve enterCurve;
  final Curve exitCurve;

  static const AppMotion standard = AppMotion(
    fast: ThemePrimitives.motionFast,
    normal: ThemePrimitives.motionNormal,
    emphasized: ThemePrimitives.motionEmphasized,
    splash: ThemePrimitives.motionSplash,
    enterCurve: ThemePrimitives.easeEnter,
    exitCurve: ThemePrimitives.easeExit,
  );

  static AppMotion of(BuildContext context) {
    final ext = Theme.of(context).extension<AppMotion>();
    assert(ext != null, 'AppMotion missing. Build ThemeData via AppTheme.');
    return ext!;
  }

  /// Resolves an animation duration, collapsing to zero under reduced motion.
  static Duration resolve(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;

  @override
  AppMotion copyWith({
    Duration? fast,
    Duration? normal,
    Duration? emphasized,
    Duration? splash,
    Curve? enterCurve,
    Curve? exitCurve,
  }) => AppMotion(
    fast: fast ?? this.fast,
    normal: normal ?? this.normal,
    emphasized: emphasized ?? this.emphasized,
    splash: splash ?? this.splash,
    enterCurve: enterCurve ?? this.enterCurve,
    exitCurve: exitCurve ?? this.exitCurve,
  );

  // Durations and curves are discrete motion roles; snap cleanly at midpoint.
  @override
  AppMotion lerp(ThemeExtension<AppMotion>? other, double t) {
    if (other is! AppMotion) return this;
    return t < 0.5 ? this : other;
  }
}
