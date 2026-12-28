import 'package:flutter/material.dart';

import '../core/constants.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'theme/app_tokens.dart';

/// Root widget for PathBondhu. Attaches hand-authored Daylight Study themes.
class PathBondhuApp extends StatelessWidget {
  const PathBondhuApp({super.key, this.themeMode = ThemeMode.light});

  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      themeAnimationStyle: AnimationStyle.noAnimation,
      home: const _BootstrapReadyScreen(),
    );
  }
}

class _BootstrapReadyScreen extends StatelessWidget {
  const _BootstrapReadyScreen();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(spacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.menu_book_rounded,
                  size: 48,
                  color: colors.primary,
                ),
                SizedBox(height: spacing.md),
                Text(
                  AppConstants.appName,
                  style: textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: spacing.sm),
                Text(
                  'Keep learning, even when your connection drops.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.inkSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
