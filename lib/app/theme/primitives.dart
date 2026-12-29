import 'package:flutter/material.dart';

/// Tier-1 design primitives named by measured perceptual value.
/// Only files under `lib/app/theme/` may reference these directly.
abstract final class ThemePrimitives {
  // Light paper & ink neutrals (approximate lightness suffix).
  static const Color neutral100 = Color(0xFFFFFFFF);
  static const Color neutral97 = Color(0xFFF6F8FB);
  static const Color neutral93 = Color(0xFFEDF2F7);
  static const Color neutral87 = Color(0xFFD7E0EA);
  static const Color neutral39 = Color(0xFF475467);
  static const Color neutral12 = Color(0xFF101828);
  static const Color neutralShadow = Color(0x140E2A2A);

  // Dark slate neutrals (hand-authored, never auto-inverted).
  static const Color slate08 = Color(0xFF0E141B);
  static const Color slate13 = Color(0xFF161F2A);
  static const Color slate16 = Color(0xFF1B2634);
  static const Color slate19 = Color(0xFF222E3D);
  static const Color slate29 = Color(0xFF334255);
  static const Color slate72 = Color(0xFFB3C0D1);
  static const Color slate94 = Color(0xFFF2F5F9);
  static const Color slateShadow = Color(0x40000000);

  // Academic teal primary tones.
  static const Color teal28 = Color(0xFF0F5C5C);
  static const Color teal22 = Color(0xFF0A4444);
  static const Color teal17 = Color(0xFF0B3F3F);
  static const Color teal92 = Color(0xFFE3F1F0);
  static const Color teal84 = Color(0xFFC5DFDD);
  static const Color teal68 = Color(0xFF5DC2BD);
  static const Color teal18 = Color(0xFF123436);

  // Warm amber highlight & pending sync tones.
  static const Color amber38 = Color(0xFFB45309);
  static const Color amber42 = Color(0xFFC86D1F);
  static const Color amber93 = Color(0xFFFEF3E2);
  static const Color amber74 = Color(0xFFF5B75B);
  static const Color amber20 = Color(0xFF3B2811);

  // Soft category editorial washes (light & dark pairs).
  static const Color indigo94 = Color(0xFFEEF2FF);
  static const Color indigo22 = Color(0xFF1E2942);
  static const Color sage93 = Color(0xFFECF7F2);
  static const Color sage21 = Color(0xFF143129);
  static const Color sand94 = Color(0xFFFCF3E6);
  static const Color sand22 = Color(0xFF352816);
  static const Color rose94 = Color(0xFFFDEDED);
  static const Color rose22 = Color(0xFF3B1B1D);

  // Sync / outcome tones (all verified for AA contrast).
  static const Color green30 = Color(0xFF157347);
  static const Color green92 = Color(0xFFE7F5EE);
  static const Color green72 = Color(0xFF66D19E);
  static const Color green19 = Color(0xFF113323);

  static const Color red34 = Color(0xFFB42318);
  static const Color red93 = Color(0xFFFCECEB);
  static const Color red74 = Color(0xFFF28B82);
  static const Color red20 = Color(0xFF3E1816);

  // Font families bundled in `assets/fonts/`.
  static const String displayFont = 'SpaceGrotesk';
  static const String bodyFont = 'Inter';
  static const List<String> fallbackFonts = <String>['sans-serif'];

  // Motion durations & curves.
  static const Duration motionFast = Duration(milliseconds: 150);
  static const Duration motionNormal = Duration(milliseconds: 240);
  static const Duration motionEmphasized = Duration(milliseconds: 340);
  static const Duration motionSplash = Duration(milliseconds: 750);
  static const Curve easeEnter = Curves.easeOutCubic;
  static const Curve easeExit = Curves.easeInCubic;
}
