import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/l10n/app_strings.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_motion.dart';
import '../../app/theme/app_tokens.dart';
import '../state/preferences_notifier.dart';
import 'offline_banner.dart';
import 'window_size.dart';

/// Adaptive 4-tab shell with a floating pill dock (compact) and rail (wide).
class AdaptiveAppShell extends ConsumerWidget {
  const AdaptiveAppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const List<({IconData icon, IconData selected, String label})> _tabs = [
    (icon: Icons.home_outlined, selected: Icons.home_rounded, label: 'Home'),
    (
      icon: Icons.menu_book_outlined,
      selected: Icons.menu_book_rounded,
      label: 'Courses',
    ),
    (
      icon: Icons.explore_outlined,
      selected: Icons.explore_rounded,
      label: 'Explore',
    ),
    (
      icon: Icons.person_outline_rounded,
      selected: Icons.person_rounded,
      label: 'Profile',
    ),
  ];

  void _go(BuildContext context, WidgetRef ref, int index) {
    fireHaptic(context, ref, (h) => h.select);
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final sizeClass = windowSizeClassFor(MediaQuery.sizeOf(context).width);
    const pendingCount = 0;
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final localizedTabs = <({IconData icon, IconData selected, String label})>[
      (icon: _tabs[0].icon, selected: _tabs[0].selected, label: s.navHome),
      (icon: _tabs[1].icon, selected: _tabs[1].selected, label: s.navCourses),
      (icon: _tabs[2].icon, selected: _tabs[2].selected, label: s.navExplore),
      (icon: _tabs[3].icon, selected: _tabs[3].selected, label: s.navProfile),
    ];
    final content = Column(
      children: <Widget>[
        const SafeArea(bottom: false, child: OfflineBanner()),
        Expanded(child: navigationShell),
      ],
    );

    if (sizeClass == WindowSizeClass.compact) {
      return Scaffold(
        extendBody: true,
        body: content,
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              spacing.lg,
              0,
              spacing.lg,
              spacing.md,
            ),
            child: _FloatingNavDock(
              tabs: localizedTabs,
              currentIndex: navigationShell.currentIndex,
              pendingCount: pendingCount,
              onSelect: (i) => _go(context, ref, i),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: <Widget>[
          SafeArea(
            right: false,
            child: NavigationRail(
              backgroundColor: colors.surface,
              indicatorColor: colors.primarySoft,
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: (i) => _go(context, ref, i),
              labelType: NavigationRailLabelType.all,
              destinations: <NavigationRailDestination>[
                for (var i = 0; i < localizedTabs.length; i++)
                  NavigationRailDestination(
                    icon: _TabIcon(
                      icon: localizedTabs[i].icon,
                      showDot: i == 3 && pendingCount > 0,
                      color: colors.inkSecondary,
                    ),
                    selectedIcon: _TabIcon(
                      icon: localizedTabs[i].selected,
                      showDot: i == 3 && pendingCount > 0,
                      color: colors.primary,
                    ),
                    label: Text(localizedTabs[i].label),
                  ),
              ],
            ),
          ),
          VerticalDivider(width: 1, color: colors.border),
          Expanded(child: content),
        ],
      ),
    );
  }
}

class _FloatingNavDock extends StatelessWidget {
  const _FloatingNavDock({
    required this.tabs,
    required this.currentIndex,
    required this.pendingCount,
    required this.onSelect,
  });

  final List<({IconData icon, IconData selected, String label})> tabs;
  final int currentIndex;
  final int pendingCount;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final shapes = AppShapes.of(context);
    final spacing = AppSpacing.of(context);
    final motion = AppMotion.of(context);
    final animDuration = AppMotion.resolve(context, motion.fast);

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: colors.dockSurface,
        shape: shapes.pillShape(),
        shadows: <BoxShadow>[
          BoxShadow(
            color: colors.shadowTint,
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(spacing.xs + 2),
        child: Row(
          children: <Widget>[
            for (var i = 0; i < tabs.length; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == currentIndex,
                  label: tabs[i].label,
                  child: InkWell(
                    onTap: () => onSelect(i),
                    customBorder: shapes.pillShape(),
                    child: AnimatedContainer(
                      duration: animDuration,
                      curve: motion.enterCurve,
                      constraints: BoxConstraints(minHeight: spacing.touchTarget + 4),
                      padding: EdgeInsets.symmetric(
                        horizontal: spacing.xs,
                        vertical: spacing.xs + 2,
                      ),
                      decoration: ShapeDecoration(
                        color: i == currentIndex
                            ? colors.primarySoft
                            : colors.dockSurface,
                        shape: shapes.pillShape(),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          _TabIcon(
                            icon: i == currentIndex
                                ? tabs[i].selected
                                : tabs[i].icon,
                            showDot: i == 3 && pendingCount > 0,
                            color: i == currentIndex
                                ? colors.primary
                                : colors.inkSecondary,
                          ),
                          SizedBox(height: spacing.xs / 2),
                          ExcludeSemantics(
                            child: Text(
                              tabs[i].label,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: i == currentIndex
                                        ? colors.primary
                                        : colors.inkSecondary,
                                    fontWeight: i == currentIndex
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TabIcon extends StatelessWidget {
  const _TabIcon({
    required this.icon,
    required this.showDot,
    required this.color,
  });

  final IconData icon;
  final bool showDot;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final shapes = AppShapes.of(context);
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        ExcludeSemantics(child: Icon(icon, size: 22, color: color)),
        if (showDot)
          Positioned(
            top: -2,
            right: -4,
            child: ExcludeSemantics(
              child: Container(
                width: 8,
                height: 8,
                decoration: ShapeDecoration(
                  color: colors.statusPending,
                  shape: shapes.pillShape(
                    side: BorderSide(color: colors.dockSurface, width: 1.5),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
