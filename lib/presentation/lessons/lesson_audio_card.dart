import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';

/// Standard playback speeds shared by audio and video players.
const List<double> kPlaybackSpeeds = <double>[0.75, 1.0, 1.25, 1.5, 2.0];

/// Formats seconds as `mm:ss` (or `h:mm:ss` for long lectures).
String formatMediaSeconds(int totalSeconds) {
  final total = totalSeconds < 0 ? 0 : totalSeconds;
  final h = total ~/ 3600;
  final m = ((total % 3600) ~/ 60).toString().padLeft(2, '0');
  final s = (total % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:$m:$s' : '$m:$s';
}

/// Formats a media duration as `mm:ss` (or `h:mm:ss` for long lectures).
String formatMediaTime(Duration d) => formatMediaSeconds(d.inSeconds);

/// Formats a numeric speed value as a compact label (e.g. `1x`, `1.25x`).
String formatSpeedLabel(double speed) {
  if (speed == speed.roundToDouble()) return '${speed.toInt()}x';
  return '${speed}x';
}

/// Compact pill menu button for choosing playback speed (`0.75x` – `2x`).
class PlaybackSpeedButton extends StatelessWidget {
  const PlaybackSpeedButton({
    super.key,
    required this.speed,
    required this.onSelected,
  });

  final double speed;
  final ValueChanged<double> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final label = formatSpeedLabel(speed);

    return Semantics(
      button: true,
      label: 'Playback speed $label. Double tap to change.',
      child: PopupMenuButton<double>(
        tooltip: 'Playback speed',
        initialValue: speed,
        onSelected: onSelected,
        shape: shapes.controlShape(side: BorderSide(color: colors.border)),
        color: colors.surface,
        itemBuilder: (context) => <PopupMenuEntry<double>>[
          for (final s in kPlaybackSpeeds)
            PopupMenuItem<double>(
              value: s,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  SizedBox(
                    width: 22,
                    child: s == speed
                        ? ExcludeSemantics(
                            child: Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: colors.primary,
                            ),
                          )
                        : null,
                  ),
                  SizedBox(width: spacing.xs),
                  Text(
                    formatSpeedLabel(s),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: s == speed ? colors.primary : colors.inkPrimary,
                      fontFeatures: AppTypography.tabularFigures,
                    ),
                  ),
                ],
              ),
            ),
        ],
        child: Container(
          constraints: BoxConstraints(
            minHeight: spacing.touchTarget,
            minWidth: spacing.touchTarget,
          ),
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: spacing.md),
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: colors.surfaceMuted,
              shape: shapes.pillShape(side: BorderSide(color: colors.border)),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: spacing.md,
                vertical: spacing.xs + 2,
              ),
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: colors.inkPrimary,
                  fontFeatures: AppTypography.tabularFigures,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Editorial podcast studio card for audio lessons with a zero-allocation
/// progress waveform, tabular timestamps, seek buttons, and speed selector.
class LessonAudioCard extends StatelessWidget {
  const LessonAudioCard({
    super.key,
    required this.title,
    required this.category,
    required this.isPlaying,
    required this.posMs,
    required this.maxMs,
    required this.speed,
    required this.onTogglePlay,
    required this.onSeekMs,
    required this.onSelectSpeed,
  });

  final String title;
  final String category;
  final bool isPlaying;
  final int posMs;
  final int maxMs;
  final double speed;
  final VoidCallback onTogglePlay;
  final ValueChanged<int> onSeekMs;
  final ValueChanged<double> onSelectSpeed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;
    final wash = category.trim().isNotEmpty
        ? colors.washForCategory(category)
        : colors.washSand;
    final safeMax = maxMs < 1 ? 1 : maxMs;
    final safePos = posMs.clamp(0, safeMax);
    final progress = safePos / safeMax;
    final atEnd = maxMs > 0 && safePos >= maxMs - 500;
    final elapsedLabel = formatMediaSeconds(safePos ~/ 1000);
    final totalLabel = formatMediaSeconds(maxMs ~/ 1000);

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: colors.surface,
        shape: shapes.cardShape(side: BorderSide(color: colors.border)),
      ),
      child: ClipRRect(
        borderRadius: shapes.cardRadius,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              color: wash,
              padding: EdgeInsets.all(spacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        width: 52,
                        height: 52,
                        decoration: ShapeDecoration(
                          color: colors.heroSurface,
                          shape: shapes.controlShape(),
                        ),
                        child: ExcludeSemantics(
                          child: Icon(
                            Icons.headphones_rounded,
                            color: colors.onHero,
                            size: 26,
                          ),
                        ),
                      ),
                      SizedBox(width: spacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            DecoratedBox(
                              decoration: ShapeDecoration(
                                color: colors.surface,
                                shape: shapes.pillShape(
                                  side: BorderSide(color: colors.border),
                                ),
                              ),
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: spacing.sm + 2,
                                  vertical: spacing.xs,
                                ),
                                child: Text(
                                  'AUDIO STUDIO',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: spacing.sm),
                            Text(
                              title.trim().isNotEmpty
                                  ? title
                                  : 'Audio lesson',
                              style: textTheme.titleLarge,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: spacing.xl),
                  _InteractiveWaveform(
                    progress: progress,
                    posMs: safePos,
                    maxMs: safeMax,
                    elapsedLabel: elapsedLabel,
                    totalLabel: totalLabel,
                    playedColor: colors.primary,
                    unplayedColor: colors.inkSecondary.withValues(alpha: 0.28),
                    headColor: colors.accent,
                    onSeekMs: onSeekMs,
                  ),
                  SizedBox(height: spacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        elapsedLabel,
                        style: textTheme.labelMedium?.copyWith(
                          color: colors.inkPrimary,
                          fontFeatures: AppTypography.tabularFigures,
                        ),
                      ),
                      Text(
                        totalLabel,
                        style: textTheme.labelMedium?.copyWith(
                          color: colors.inkSecondary,
                          fontFeatures: AppTypography.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: spacing.md,
                vertical: spacing.sm,
              ),
              child: Row(
                children: <Widget>[
                  IconButton(
                    tooltip: 'Back 10 seconds',
                    constraints: BoxConstraints(
                      minWidth: spacing.touchTarget,
                      minHeight: spacing.touchTarget,
                    ),
                    onPressed: () =>
                        onSeekMs((safePos - 10000).clamp(0, safeMax)),
                    icon: const Icon(Icons.replay_10_rounded),
                  ),
                  SizedBox(width: spacing.xs),
                  SizedBox(
                    width: 52,
                    height: 52,
                    child: IconButton.filled(
                      tooltip: isPlaying
                          ? 'Pause audio'
                          : (atEnd ? 'Replay audio from start' : 'Play audio'),
                      onPressed: onTogglePlay,
                      style: IconButton.styleFrom(
                        backgroundColor: colors.primary,
                        foregroundColor: colors.onPrimary,
                      ),
                      icon: Icon(
                        isPlaying
                            ? Icons.pause_rounded
                            : (atEnd
                                  ? Icons.replay_rounded
                                  : Icons.play_arrow_rounded),
                        size: 28,
                      ),
                    ),
                  ),
                  SizedBox(width: spacing.xs),
                  IconButton(
                    tooltip: 'Forward 10 seconds',
                    constraints: BoxConstraints(
                      minWidth: spacing.touchTarget,
                      minHeight: spacing.touchTarget,
                    ),
                    onPressed: () =>
                        onSeekMs((safePos + 10000).clamp(0, safeMax)),
                    icon: const Icon(Icons.forward_10_rounded),
                  ),
                  const Spacer(),
                  PlaybackSpeedButton(speed: speed, onSelected: onSelectSpeed),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InteractiveWaveform extends StatelessWidget {
  const _InteractiveWaveform({
    required this.progress,
    required this.posMs,
    required this.maxMs,
    required this.elapsedLabel,
    required this.totalLabel,
    required this.playedColor,
    required this.unplayedColor,
    required this.headColor,
    required this.onSeekMs,
  });

  final double progress;
  final int posMs;
  final int maxMs;
  final String elapsedLabel;
  final String totalLabel;
  final Color playedColor;
  final Color unplayedColor;
  final Color headColor;
  final ValueChanged<int> onSeekMs;

  void _seekFromDx(double dx, double width) {
    if (width <= 0) return;
    final ratio = (dx / width).clamp(0.0, 1.0);
    onSeekMs((ratio * maxMs).round());
  }

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return Semantics(
          slider: true,
          label: 'Audio playback position',
          value: '$elapsedLabel of $totalLabel',
          onIncrease: () => onSeekMs((posMs + 10000).clamp(0, maxMs)),
          onDecrease: () => onSeekMs((posMs - 10000).clamp(0, maxMs)),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _seekFromDx(d.localPosition.dx, width),
            onHorizontalDragUpdate: (d) =>
                _seekFromDx(d.localPosition.dx, width),
            child: SizedBox(
              height: spacing.touchTarget + 8,
              width: double.infinity,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _WaveformPainter(
                    progress: progress,
                    playedColor: playedColor,
                    unplayedColor: unplayedColor,
                    headColor: headColor,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Zero-allocation stylized podcast waveform painter with snapshotted colors.
class _WaveformPainter extends CustomPainter {
  _WaveformPainter({
    required this.progress,
    required this.playedColor,
    required this.unplayedColor,
    required this.headColor,
  }) : _playedPaint = Paint()
         ..color = playedColor
         ..strokeCap = StrokeCap.round
         ..style = PaintingStyle.stroke,
       _unplayedPaint = Paint()
         ..color = unplayedColor
         ..strokeCap = StrokeCap.round
         ..style = PaintingStyle.stroke,
       _headPaint = Paint()
         ..color = headColor
         ..style = PaintingStyle.fill;

  final double progress;
  final Color playedColor;
  final Color unplayedColor;
  final Color headColor;
  final Paint _playedPaint;
  final Paint _unplayedPaint;
  final Paint _headPaint;

  static const List<double> _bars = <double>[
    0.26, 0.42, 0.64, 0.48, 0.80, 0.62, 0.34, 0.72, 0.94, 0.68,
    0.52, 0.38, 0.76, 0.88, 0.56, 0.30, 0.66, 0.84, 0.96, 0.70,
    0.44, 0.58, 0.82, 0.60, 0.36, 0.74, 0.90, 0.64, 0.46, 0.78,
    0.54, 0.32, 0.68, 0.86, 0.52, 0.40, 0.62, 0.44, 0.30, 0.22,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final count = _bars.length;
    final step = size.width / count;
    final barWidth = (step * 0.52).clamp(2.0, 5.0);
    _playedPaint.strokeWidth = barWidth;
    _unplayedPaint.strokeWidth = barWidth;

    final centerY = size.height / 2;
    final maxHalf = (size.height - barWidth) * 0.46;
    final cutoffX = size.width * progress.clamp(0.0, 1.0);

    for (var i = 0; i < count; i++) {
      final x = step * i + step * 0.5;
      final half = _bars[i] * maxHalf;
      canvas.drawLine(
        Offset(x, centerY - half),
        Offset(x, centerY + half),
        x <= cutoffX ? _playedPaint : _unplayedPaint,
      );
    }

    final headX = cutoffX.clamp(barWidth, size.width - barWidth);
    canvas.drawCircle(Offset(headX, centerY), barWidth + 2, _headPaint);
  }

  @override
  bool shouldRepaint(_WaveformPainter old) =>
      old.progress != progress ||
      old.playedColor != playedColor ||
      old.unplayedColor != unplayedColor ||
      old.headColor != headColor;
}
