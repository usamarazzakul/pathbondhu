import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// Geometric PathBondhu emblem: bookmark ribbon crossed by an amber study path.
class PathBondhuMark extends StatelessWidget {
  const PathBondhuMark({
    super.key,
    this.size = 40,
    this.progress = 1.0,
    this.inverted = false,
  });

  final double size;
  final double progress;
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      image: true,
      label: 'PathBondhu logo',
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(size),
          painter: _PathBondhuMarkPainter(
            bgColor: inverted ? colors.onHero : colors.heroSurface,
            pathColor: inverted ? colors.heroSurface : colors.onHero,
            dotColor: colors.accent,
            progress: progress.clamp(0.0, 1.0),
          ),
        ),
      ),
    );
  }
}

class _PathBondhuMarkPainter extends CustomPainter {
  _PathBondhuMarkPainter({
    required this.bgColor,
    required this.pathColor,
    required this.dotColor,
    required this.progress,
  }) : _bgPaint = Paint()..color = bgColor,
       _dotPaint = Paint()..color = dotColor,
       _pathPaint = Paint()
         ..color = pathColor
         ..style = PaintingStyle.stroke
         ..strokeCap = StrokeCap.round
         ..strokeJoin = StrokeJoin.round;

  final Color bgColor;
  final Color pathColor;
  final Color dotColor;
  final double progress;
  final Paint _bgPaint;
  final Paint _dotPaint;
  final Paint _pathPaint;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(w * 0.28),
    );
    canvas.drawRRect(rect, _bgPaint);

    // Draw open bookmark ribbon silhouette subtly along top/bottom.
    _pathPaint.strokeWidth = w * 0.085;
    final path = Path()
      ..moveTo(w * 0.24, h * 0.72)
      ..cubicTo(
        w * 0.28, h * 0.42,
        w * 0.56, h * 0.62,
        w * 0.72, h * 0.30,
      );

    final metrics = path.computeMetrics().toList(growable: false);
    if (metrics.isNotEmpty) {
      final metric = metrics.first;
      final drawn = metric.extractPath(0, metric.length * progress);
      canvas.drawPath(drawn, _pathPaint);

      final tangent = metric.getTangentForOffset(metric.length * progress);
      if (tangent != null && progress > 0.1) {
        canvas.drawCircle(tangent.position, w * 0.10, _dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(_PathBondhuMarkPainter old) =>
      old.progress != progress ||
      old.bgColor != bgColor ||
      old.pathColor != pathColor ||
      old.dotColor != dotColor;
}
