import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';

/// Circular completion ring with snapshotted token colors and tabular percent.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.percent,
    this.size = 64,
    this.strokeWidth = 6,
    this.onDarkSurface = false,
  });

  final int percent;
  final double size;
  final double strokeWidth;
  final bool onDarkSurface;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final clamped = percent.clamp(0, 100);
    final trackColor = onDarkSurface ? colors.onHeroMuted.withValues(alpha: 0.28) : colors.surfaceMuted;
    final fillColor = onDarkSurface ? colors.accent : colors.primary;
    final textColor = onDarkSurface ? colors.onHero : colors.inkPrimary;

    return Semantics(
      label: '$clamped percent complete',
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            RepaintBoundary(
              child: CustomPaint(
                size: Size.square(size),
                painter: _RingPainter(
                  fraction: clamped / 100,
                  trackColor: trackColor,
                  fillColor: fillColor,
                  strokeWidth: strokeWidth,
                ),
              ),
            ),
            ExcludeSemantics(
              child: Text(
                '$clamped%',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: textColor,
                  fontWeight: FontWeight.w700,
                  fontFeatures: AppTypography.tabularFigures,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.fraction,
    required this.trackColor,
    required this.fillColor,
    required this.strokeWidth,
  }) : _trackPaint = Paint()
         ..color = trackColor
         ..style = PaintingStyle.stroke
         ..strokeWidth = strokeWidth,
       _fillPaint = Paint()
         ..color = fillColor
         ..style = PaintingStyle.stroke
         ..strokeWidth = strokeWidth
         ..strokeCap = StrokeCap.round;

  final double fraction;
  final Color trackColor;
  final Color fillColor;
  final double strokeWidth;
  final Paint _trackPaint;
  final Paint _fillPaint;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - strokeWidth) / 2;
    canvas.drawCircle(center, radius, _trackPaint);
    if (fraction > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        math.pi * 2 * fraction,
        false,
        _fillPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.fraction != fraction ||
      old.trackColor != trackColor ||
      old.fillColor != fillColor ||
      old.strokeWidth != strokeWidth;
}
