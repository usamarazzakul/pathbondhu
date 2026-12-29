import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Central event-to-intensity haptic map so call sites never pick raw impacts.
@immutable
class HapticTheme extends ThemeExtension<HapticTheme> {
  const HapticTheme({this.select, this.commit, this.reject, this.success});

  final Future<void> Function()? select;
  final Future<void> Function()? commit;
  final Future<void> Function()? reject;
  final Future<void> Function()? success;

  static const HapticTheme standard = HapticTheme(
    select: HapticFeedback.selectionClick,
    commit: HapticFeedback.lightImpact,
    reject: HapticFeedback.lightImpact,
    success: HapticFeedback.mediumImpact,
  );

  static HapticTheme of(BuildContext context) {
    final ext = Theme.of(context).extension<HapticTheme>();
    assert(ext != null, 'HapticTheme missing. Build ThemeData via AppTheme.');
    return ext!;
  }

  @override
  HapticTheme copyWith({
    Future<void> Function()? select,
    Future<void> Function()? commit,
    Future<void> Function()? reject,
    Future<void> Function()? success,
  }) => HapticTheme(
    select: select ?? this.select,
    commit: commit ?? this.commit,
    reject: reject ?? this.reject,
    success: success ?? this.success,
  );

  // Discrete callbacks; snap at midpoint.
  @override
  HapticTheme lerp(ThemeExtension<HapticTheme>? other, double t) {
    if (other is! HapticTheme) return this;
    return t < 0.5 ? this : other;
  }
}
