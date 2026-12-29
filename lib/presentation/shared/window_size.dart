/// Material 3 window size classes used across adaptive shells and grids.
enum WindowSizeClass { compact, medium, expanded, large }

WindowSizeClass windowSizeClassFor(double width) => switch (width) {
  < 600 => WindowSizeClass.compact,
  < 840 => WindowSizeClass.medium,
  < 1200 => WindowSizeClass.expanded,
  _ => WindowSizeClass.large,
};
