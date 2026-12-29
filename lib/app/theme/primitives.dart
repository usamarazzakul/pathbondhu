import 'package:flutter/material.dart';

/// Tier-1 design primitives named by measured perceptual value.
/// Palette: Oxford Cobalt + Neutral Alabaster / Graphite + Burnished Gold.
/// Only files under `lib/app/theme/` may reference these directly.
abstract final class ThemePrimitives {
  // Light paper & neutral stone-ink surfaces.
  static const Color neutral100 = Color(0xFFFFFFFF);
  static const Color neutral97 = Color(0xFFF7F8FA);
  static const Color neutral93 = Color(0xFFECEEF3);
  static const Color neutral87 = Color(0xFFDCDFE8);
  static const Color neutral39 = Color(0xFF525866);
  static const Color neutral12 = Color(0xFF12141A);
  static const Color neutralShadow = Color(0x120F172A);

  // Dark neutral graphite surfaces (clean charcoal, never green-tinted).
  static const Color slate08 = Color(0xFF0E1015);
  static const Color slate13 = Color(0xFF161920);
  static const Color slate16 = Color(0xFF1C2029);
  static const Color slate19 = Color(0xFF232833);
  static const Color slate29 = Color(0xFF313847);
  static const Color slate72 = Color(0xFFB4BCCB);
  static const Color slate94 = Color(0xFFF2F4F8);
  static const Color slateShadow = Color(0x52000000);

  // Primary academic accent: Oxford Cobalt / Royal Ink Blue.
  static const Color teal28 = Color(0xFF1E40AF); // primary light
  static const Color teal22 = Color(0xFF172F82); // primary pressed
  static const Color teal17 = Color(0xFF172554); // hero surface light
  static const Color teal92 = Color(0xFFE8EEFC); // primary soft light
  static const Color teal84 = Color(0xFFC7D5F7); // on hero muted light
  static const Color teal68 = Color(0xFF7FA6FF); // primary dark
  static const Color teal18 = Color(0xFF1A2540); // hero & primary soft dark

  // Highlight / bookmark ribbon accent: Burnished Gold.
  static const Color amber38 = Color(0xFF9A5B04); // pending light (>=4.5 on soft)
  static const Color amber42 = Color(0xFFA16207); // accent light
  static const Color amber93 = Color(0xFFFAF3E0); // soft gold light
  static const Color amber74 = Color(0xFFEEC25E); // accent / pending dark
  static const Color amber20 = Color(0xFF332914); // soft gold dark

  // Refined editorial category washes (harmonious Oxford Cobalt & neutral slate pairs).
  static const Color indigo94 = Color(0xFFECEFFA);
  static const Color indigo22 = Color(0xFF1C2333);
  static const Color sage93 = Color(0xFFECF3F1);
  static const Color sage21 = Color(0xFF1B242B);
  static const Color sand94 = Color(0xFFF3F1EC);
  static const Color sand22 = Color(0xFF21242D);
  static const Color rose94 = Color(0xFFEEF1F8);
  static const Color rose22 = Color(0xFF1D2230);

  // Semantic outcome tones (all verified >= 4.5:1 AA contrast).
  static const Color green30 = Color(0xFF166534);
  static const Color green92 = Color(0xFFE7F4EC);
  static const Color green72 = Color(0xFF63D48B);
  static const Color green19 = Color(0xFF132E1E);

  static const Color red34 = Color(0xFFB91C1C);
  static const Color red93 = Color(0xFFFCECEC);
  static const Color red74 = Color(0xFFF48787);
  static const Color red20 = Color(0xFF3A1A1A);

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
