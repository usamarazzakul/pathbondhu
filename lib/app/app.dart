import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants.dart';
import 'router.dart';
import 'theme/app_theme.dart';

/// Root widget for PathBondhu wired to `go_router` and Daylight Study themes.
class PathBondhuApp extends ConsumerWidget {
  const PathBondhuApp({super.key, this.themeMode = ThemeMode.light});

  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      themeAnimationStyle: AnimationStyle.noAnimation,
      routerConfig: router,
    );
  }
}
