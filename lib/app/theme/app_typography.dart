import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'primitives.dart';

/// Builds the bundled Space Grotesk + Inter text scale for Daylight Study.
abstract final class AppTypography {
  static const List<FontFeature> tabularFigures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static TextTheme build(AppColors colors) {
    TextStyle display(double size, FontWeight weight, double height) =>
        TextStyle(
          fontFamily: ThemePrimitives.displayFont,
          fontFamilyFallback: ThemePrimitives.fallbackFonts,
          fontSize: size,
          fontWeight: weight,
          height: height,
          letterSpacing: -0.3,
          color: colors.inkPrimary,
        );

    TextStyle body(
      double size,
      FontWeight weight,
      double height, {
      Color? color,
    }) => TextStyle(
      fontFamily: ThemePrimitives.bodyFont,
      fontFamilyFallback: ThemePrimitives.fallbackFonts,
      fontSize: size,
      fontWeight: weight,
      height: height,
      color: color ?? colors.inkPrimary,
    );

    return TextTheme(
      headlineLarge: display(28, FontWeight.w700, 1.2),
      headlineMedium: display(22, FontWeight.w700, 1.25),
      titleLarge: display(18, FontWeight.w600, 1.3),
      titleMedium: body(16, FontWeight.w600, 1.35),
      titleSmall: body(14, FontWeight.w600, 1.35),
      bodyLarge: body(16, FontWeight.w400, 1.5),
      bodyMedium: body(14, FontWeight.w400, 1.5),
      bodySmall: body(12, FontWeight.w400, 1.4, color: colors.inkSecondary),
      labelLarge: body(14, FontWeight.w600, 1.2),
      labelMedium: body(12, FontWeight.w600, 1.2, color: colors.inkSecondary),
      labelSmall: body(11, FontWeight.w500, 1.2, color: colors.inkSecondary),
    );
  }
}
