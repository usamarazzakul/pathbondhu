import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathbondhu/app/theme/app_colors.dart';

double _contrastRatio(Color a, Color b) {
  final l1 = math.max(a.computeLuminance(), b.computeLuminance());
  final l2 = math.min(a.computeLuminance(), b.computeLuminance());
  return (l1 + 0.05) / (l2 + 0.05);
}

void _verifyPalette(String name, AppColors c) {
  final pairs = <(String, Color, Color)>[
    ('inkPrimary on canvas', c.inkPrimary, c.canvas),
    ('inkPrimary on surface', c.inkPrimary, c.surface),
    ('inkSecondary on canvas', c.inkSecondary, c.canvas),
    ('inkSecondary on surface', c.inkSecondary, c.surface),
    ('inkSecondary on surfaceMuted', c.inkSecondary, c.surfaceMuted),
    ('onPrimary on primary', c.onPrimary, c.primary),
    ('onHero on heroSurface', c.onHero, c.heroSurface),
    ('onHeroMuted on heroSurface', c.onHeroMuted, c.heroSurface),
    ('heroSurface on onHero', c.heroSurface, c.onHero),
    ('primary on surface', c.primary, c.surface),
    ('primary on primarySoft', c.primary, c.primarySoft),
    ('statusSynced on statusSyncedSoft', c.statusSynced, c.statusSyncedSoft),
    ('statusPending on statusPendingSoft', c.statusPending, c.statusPendingSoft),
    ('statusOffline on statusOfflineSoft', c.statusOffline, c.statusOfflineSoft),
    ('statusError on statusErrorSoft', c.statusError, c.statusErrorSoft),
    ('statusError on surface', c.statusError, c.surface),
  ];

  for (final (label, fg, bg) in pairs) {
    final ratio = _contrastRatio(fg, bg);
    expect(
      ratio,
      greaterThanOrEqualTo(4.5),
      reason: '$name theme "$label" ratio ${ratio.toStringAsFixed(2)}:1 < 4.5:1',
    );
  }
}

void main() {
  test('Daylight Study light palette passes WCAG AA 4.5:1', () {
    _verifyPalette('Light', AppColors.light);
  });

  test('Daylight Study dark palette passes WCAG AA 4.5:1', () {
    _verifyPalette('Dark', AppColors.dark);
  });
}
