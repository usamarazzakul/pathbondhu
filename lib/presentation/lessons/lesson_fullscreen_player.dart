import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_motion.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../domain/entities/progress.dart';
import 'lesson_audio_card.dart';

/// Opens an immersive edge-to-edge fullscreen view sharing the live [controller].
/// Never locks device orientation: rotating the phone naturally switches layout.
Future<void> openFullscreenVideo({
  required BuildContext context,
  required VideoPlayerController controller,
  required String title,
  required List<NoteEntity> bookmarks,
  required double speed,
  required VoidCallback onTogglePlay,
  required ValueChanged<int> onSeekMs,
  required ValueChanged<double> onSelectSpeed,
  ValueChanged<int>? onAddBookmark,
}) {
  return Navigator.of(context).push<void>(
    PageRouteBuilder<void>(
      opaque: true,
      transitionDuration: AppMotion.resolve(
        context,
        AppMotion.of(context).normal,
      ),
      reverseTransitionDuration: AppMotion.resolve(
        context,
        AppMotion.of(context).fast,
      ),
      pageBuilder: (routeContext, _, _) => _FullscreenVideoPage(
        controller: controller,
        title: title,
        bookmarks: bookmarks,
        initialSpeed: speed,
        onTogglePlay: onTogglePlay,
        onSeekMs: onSeekMs,
        onSelectSpeed: onSelectSpeed,
        onAddBookmark: onAddBookmark,
      ),
      transitionsBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
}

class _FullscreenVideoPage extends StatefulWidget {
  const _FullscreenVideoPage({
    required this.controller,
    required this.title,
    required this.bookmarks,
    required this.initialSpeed,
    required this.onTogglePlay,
    required this.onSeekMs,
    required this.onSelectSpeed,
    this.onAddBookmark,
  });

  final VideoPlayerController controller;
  final String title;
  final List<NoteEntity> bookmarks;
  final double initialSpeed;
  final VoidCallback onTogglePlay;
  final ValueChanged<int> onSeekMs;
  final ValueChanged<double> onSelectSpeed;
  final ValueChanged<int>? onAddBookmark;

  @override
  State<_FullscreenVideoPage> createState() => _FullscreenVideoPageState();
}

class _FullscreenVideoPageState extends State<_FullscreenVideoPage> {
  bool _controlsVisible = true;
  late double _speed = widget.initialSpeed;

  void _onControllerTick() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerTick);
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky));
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerTick);
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    super.dispose();
  }

  void _toggleControls() => setState(() => _controlsVisible = !_controlsVisible);

  void _handleSpeed(double s) {
    setState(() => _speed = s);
    widget.onSelectSpeed(s);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final motion = AppMotion.of(context);
    final textTheme = Theme.of(context).textTheme;

    final val = widget.controller.value;
    final maxMs = val.duration.inMilliseconds.clamp(1, 1 << 31);
    final posMs = val.position.inMilliseconds.clamp(0, maxMs);
    final atEnd = val.duration.inMilliseconds > 0 && posMs >= maxMs - 500;
    final ratio = val.aspectRatio > 0 ? val.aspectRatio : 16 / 9;
    final currentSec = val.position.inSeconds;
    final bookmarkedHere = widget.bookmarks.any(
      (b) => b.atSeconds != null && (b.atSeconds! - currentSec).abs() <= 1,
    );

    return Scaffold(
      backgroundColor: colors.heroSurface,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggleControls,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            Center(
              child: AspectRatio(
                aspectRatio: ratio,
                child: VideoPlayer(widget.controller),
              ),
            ),
            AnimatedOpacity(
              opacity: _controlsVisible ? 1 : 0,
              duration: AppMotion.resolve(context, motion.fast),
              child: IgnorePointer(
                ignoring: !_controlsVisible,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.heroSurface.withValues(alpha: 0.45),
                  ),
                  child: SafeArea(
                    child: Column(
                      children: <Widget>[
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: spacing.md,
                            vertical: spacing.sm,
                          ),
                          child: Row(
                            children: <Widget>[
                              IconButton(
                                tooltip: 'Exit fullscreen',
                                constraints: BoxConstraints(
                                  minWidth: spacing.touchTarget,
                                  minHeight: spacing.touchTarget,
                                ),
                                onPressed: () => Navigator.of(context).pop(),
                                icon: Icon(
                                  Icons.close_rounded,
                                  color: colors.onHero,
                                ),
                              ),
                              SizedBox(width: spacing.sm),
                              Expanded(
                                child: Text(
                                  widget.title,
                                  style: textTheme.titleMedium?.copyWith(
                                    color: colors.onHero,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (widget.onAddBookmark != null)
                                IconButton(
                                  tooltip: bookmarkedHere
                                      ? 'Bookmarked here'
                                      : 'Bookmark this timestamp',
                                  constraints: BoxConstraints(
                                    minWidth: spacing.touchTarget,
                                    minHeight: spacing.touchTarget,
                                  ),
                                  onPressed: () =>
                                      widget.onAddBookmark!(currentSec),
                                  icon: Icon(
                                    bookmarkedHere
                                        ? Icons.bookmark_rounded
                                        : Icons.bookmark_add_outlined,
                                    color: bookmarkedHere
                                        ? colors.accent
                                        : colors.onHero,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            IconButton(
                              tooltip: 'Back 10 seconds',
                              constraints: BoxConstraints(
                                minWidth: spacing.touchTarget + 8,
                                minHeight: spacing.touchTarget + 8,
                              ),
                              onPressed: () => widget.onSeekMs(posMs - 10000),
                              icon: Icon(
                                Icons.replay_10_rounded,
                                size: 32,
                                color: colors.onHero,
                              ),
                            ),
                            SizedBox(width: spacing.lg),
                            IconButton.filled(
                              tooltip: val.isPlaying
                                  ? 'Pause'
                                  : (atEnd ? 'Replay' : 'Play'),
                              constraints: const BoxConstraints(
                                minWidth: 64,
                                minHeight: 64,
                              ),
                              style: IconButton.styleFrom(
                                backgroundColor: colors.onHero,
                                foregroundColor: colors.heroSurface,
                              ),
                              onPressed: widget.onTogglePlay,
                              icon: Icon(
                                val.isPlaying
                                    ? Icons.pause_rounded
                                    : (atEnd
                                          ? Icons.replay_rounded
                                          : Icons.play_arrow_rounded),
                                size: 34,
                              ),
                            ),
                            SizedBox(width: spacing.lg),
                            IconButton(
                              tooltip: 'Forward 10 seconds',
                              constraints: BoxConstraints(
                                minWidth: spacing.touchTarget + 8,
                                minHeight: spacing.touchTarget + 8,
                              ),
                              onPressed: () => widget.onSeekMs(posMs + 10000),
                              icon: Icon(
                                Icons.forward_10_rounded,
                                size: 32,
                                color: colors.onHero,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            spacing.lg,
                            0,
                            spacing.lg,
                            spacing.md,
                          ),
                          child: Column(
                            children: <Widget>[
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final trackWidth =
                                      (constraints.maxWidth - 48)
                                          .clamp(0.0, double.infinity);
                                  return Stack(
                                    alignment: Alignment.centerLeft,
                                    children: <Widget>[
                                      SliderTheme(
                                        data: SliderTheme.of(context).copyWith(
                                          activeTrackColor: colors.onHero,
                                          inactiveTrackColor: colors.onHeroMuted
                                              .withValues(alpha: 0.4),
                                          thumbColor: colors.onHero,
                                        ),
                                        child: Slider(
                                          value: posMs.toDouble(),
                                          max: maxMs.toDouble(),
                                          onChanged: (v) =>
                                              widget.onSeekMs(v.round()),
                                        ),
                                      ),
                                      for (final b in widget.bookmarks)
                                        if (b.atSeconds != null && maxMs > 0)
                                          Positioned(
                                            left: 24 +
                                                ((b.atSeconds! * 1000) / maxMs)
                                                        .clamp(0.0, 1.0) *
                                                    trackWidth -
                                                2,
                                            child: ExcludeSemantics(
                                              child: IgnorePointer(
                                                child: Container(
                                                  width: 4,
                                                  height: 14,
                                                  decoration: ShapeDecoration(
                                                    color: colors.accent,
                                                    shape: shapes.pillShape(),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                    ],
                                  );
                                },
                              ),
                              Row(
                                children: <Widget>[
                                  Text(
                                    '${formatMediaTime(val.position)} / ${formatMediaTime(val.duration)}',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: colors.onHero,
                                      fontFeatures: AppTypography.tabularFigures,
                                    ),
                                  ),
                                  const Spacer(),
                                  PlaybackSpeedButton(
                                    speed: _speed,
                                    onSelected: _handleSpeed,
                                  ),
                                  IconButton(
                                    tooltip: 'Exit fullscreen',
                                    constraints: BoxConstraints(
                                      minWidth: spacing.touchTarget,
                                      minHeight: spacing.touchTarget,
                                    ),
                                    onPressed: () => Navigator.of(context).pop(),
                                    icon: Icon(
                                      Icons.fullscreen_exit_rounded,
                                      color: colors.onHero,
                                    ),
                                  ),
                                ],
                              ),
                            ],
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
