import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_motion.dart';
import 'app_tokens.dart';
import 'app_typography.dart';

/// Assembles hand-authored light and dark `ThemeData` for PathBondhu.
/// Never uses `ColorScheme.fromSeed` so every role stays explicit and tested.
abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light, AppColors.light);
  static ThemeData get dark => _build(Brightness.dark, AppColors.dark);

  static ThemeData _build(Brightness brightness, AppColors colors) {
    final shapes = AppShapes.standard;
    const spacing = AppSpacing.standard;
    final textTheme = AppTypography.build(colors);

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: colors.primary,
      onPrimary: colors.onPrimary,
      primaryContainer: colors.primarySoft,
      onPrimaryContainer: colors.inkPrimary,
      secondary: colors.accent,
      onSecondary: colors.onPrimary,
      secondaryContainer: colors.statusPendingSoft,
      onSecondaryContainer: colors.inkPrimary,
      error: colors.statusError,
      onError: colors.onPrimary,
      errorContainer: colors.statusErrorSoft,
      onErrorContainer: colors.statusError,
      surface: colors.surface,
      onSurface: colors.inkPrimary,
      surfaceContainerHighest: colors.surfaceMuted,
      onSurfaceVariant: colors.inkSecondary,
      outline: colors.border,
      outlineVariant: colors.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colors.canvas,
      textTheme: textTheme,
      dividerTheme: DividerThemeData(color: colors.border, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.canvas,
        foregroundColor: colors.inkPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: shapes.cardShape(side: BorderSide(color: colors.border)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          minimumSize: Size(spacing.touchTarget, spacing.touchTarget),
          shape: shapes.controlShape(),
          elevation: 0,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.primary,
          minimumSize: Size(spacing.touchTarget, spacing.touchTarget),
          side: BorderSide(color: colors.primary),
          shape: shapes.controlShape(),
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surface,
        border: OutlineInputBorder(
          borderRadius: shapes.controlRadius,
          borderSide: BorderSide(color: colors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: shapes.controlRadius,
          borderSide: BorderSide(color: colors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: shapes.controlRadius,
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: shapes.controlRadius,
          borderSide: BorderSide(color: colors.statusError),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.surface,
        indicatorColor: colors.primarySoft,
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelSmall?.copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? colors.primary : colors.inkSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? colors.primary : colors.inkSecondary,
          );
        }),
      ),
      extensions: <ThemeExtension<dynamic>>[
        colors,
        spacing,
        shapes,
        AppMotion.standard,
      ],
    );
  }
}
