import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import 'offline_banner.dart';
import 'window_size.dart';

/// Adaptive 4-tab shell: `NavigationBar` on compact, `NavigationRail` on wider widths.
class AdaptiveAppShell extends StatelessWidget {
  const AdaptiveAppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const List<({IconData icon, IconData selected, String label})> _tabs = [
    (icon: Icons.home_outlined, selected: Icons.home_rounded, label: 'Home'),
    (
      icon: Icons.menu_book_outlined,
      selected: Icons.menu_book_rounded,
      label: 'My Courses',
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

  void _go(int index) => navigationShell.goBranch(
    index,
    initialLocation: index == navigationShell.currentIndex,
  );

  @override
  Widget build(BuildContext context) {
    final sizeClass = windowSizeClassFor(MediaQuery.sizeOf(context).width);
    final colors = AppColors.of(context);
    final body = Column(
      children: <Widget>[
        const SafeArea(bottom: false, child: OfflineBanner()),
        Expanded(child: navigationShell),
      ],
    );

    if (sizeClass == WindowSizeClass.compact) {
      return Scaffold(
        body: body,
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: colors.border)),
          ),
          child: NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: _go,
            destinations: <NavigationDestination>[
              for (final t in _tabs)
                NavigationDestination(
                  icon: Icon(t.icon),
                  selectedIcon: Icon(t.selected),
                  label: t.label,
                ),
            ],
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
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: _go,
              labelType: NavigationRailLabelType.all,
              destinations: <NavigationRailDestination>[
                for (final t in _tabs)
                  NavigationRailDestination(
                    icon: Icon(t.icon),
                    selectedIcon: Icon(t.selected),
                    label: Text(t.label),
                  ),
              ],
            ),
          ),
          VerticalDivider(width: 1, color: colors.border),
          Expanded(child: body),
        ],
      ),
    );
  }
}
