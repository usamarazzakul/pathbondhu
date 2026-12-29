import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants.dart';
import '../presentation/state/auth_notifier.dart';
import '../presentation/state/courses_notifier.dart';
import '../presentation/state/preferences_notifier.dart';
import 'router.dart';
import 'theme/app_theme.dart';

/// Root widget for PathBondhu wired to `go_router`, lifecycle sync, and themes.
class PathBondhuApp extends ConsumerStatefulWidget {
  const PathBondhuApp({super.key});

  @override
  ConsumerState<PathBondhuApp> createState() => _PathBondhuAppState();
}

class _PathBondhuAppState extends ConsumerState<PathBondhuApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        ref.read(authProvider).value != null) {
      unawaited(ref.read(syncControllerProvider.notifier).syncNow());
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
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
