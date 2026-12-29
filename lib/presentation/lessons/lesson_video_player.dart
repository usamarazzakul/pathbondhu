import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../core/constants.dart';
import '../../core/errors/result.dart';
import '../../core/storage/token_store.dart';
import '../../domain/entities/playback.dart';
import '../state/app_providers.dart';
import 'lesson_audio_card.dart';

/// Streams lesson video or audio from `GET /lessons/{id}/playback` with resume
/// position, replay from 00:00, playback speed control, audio studio UI, and
/// honest offline fallback.
class LessonVideoPlayer extends ConsumerStatefulWidget {
  const LessonVideoPlayer({
    super.key,
    required this.lessonId,
    required this.initialResumeSeconds,
    required this.onSavePosition,
    this.title = '',
    this.category = '',
    this.isAudio = false,
    this.onPositionChanged,
  });

  final String lessonId;
  final int initialResumeSeconds;
  final ValueChanged<int> onSavePosition;
  final String title;
  final String category;
  final bool isAudio;
  final ValueChanged<int>? onPositionChanged;

  @override
  ConsumerState<LessonVideoPlayer> createState() => _LessonVideoPlayerState();
}

class _LessonVideoPlayerState extends ConsumerState<LessonVideoPlayer>
    with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  LessonPlayback? _playback;
  bool _loading = true;
  String? _error;
  int _lastSavedSec = 0;
  int _lastReportedSec = -1;
  double _speed = 1.0;

  bool get _isAudio => _playback?.kind == 'audio' || widget.isAudio;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lastSavedSec = widget.initialResumeSeconds;
    unawaited(_initPlayback());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _saveCurrentPosition();
    }
  }

  void _saveCurrentPosition() {
    final pos = _controller?.value.position.inSeconds ?? _lastSavedSec;
    if (pos > 0 && pos != _lastSavedSec) {
      _lastSavedSec = pos;
      widget.onSavePosition(pos);
    }
  }

  @override
  void didUpdateWidget(covariant LessonVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lessonId != widget.lessonId) {
      final prev = _controller;
      prev?.removeListener(_onTick);
      _controller = null;
      unawaited(prev?.dispose());
      _lastSavedSec = widget.initialResumeSeconds;
      _lastReportedSec = -1;
      _playback = null;
      unawaited(_initPlayback());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saveCurrentPosition();
    final ctrl = _controller;
    ctrl?.removeListener(_onTick);
    unawaited(ctrl?.dispose());
    super.dispose();
  }

  Future<void> _initPlayback() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await ref
        .read(learningRepositoryProvider)
        .loadLessonPlayback(widget.lessonId);
    if (!mounted) return;

    switch (res) {
      case Err<LessonPlayback>(:final failure):
        setState(() {
          _loading = false;
          _error = failure.message;
        });
      case Ok<LessonPlayback>(:final value):
        _playback = value;
        await _mountController(value);
    }
  }

  Future<void> _mountController(LessonPlayback playback) async {
    final resolvedUrl = _resolveStreamUrl(playback.preferredStreamUrl);
    if (resolvedUrl.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'No playable media link returned for this lesson.';
      });
      return;
    }

    final tokens = await ref.read(tokenStoreProvider).readTokens();
    final headers = <String, String>{
      if (tokens != null && tokens.accessToken.isNotEmpty)
        'Authorization': 'Bearer ${tokens.accessToken}',
    };

    final old = _controller;
    final ctrl = VideoPlayerController.networkUrl(
      Uri.parse(resolvedUrl),
      httpHeaders: headers,
    );
    try {
      await ctrl.initialize();
      final resume = widget.initialResumeSeconds > playback.resumeAtSeconds
          ? widget.initialResumeSeconds
          : playback.resumeAtSeconds;
      if (resume > 0 && resume < ctrl.value.duration.inSeconds - 1) {
        await ctrl.seekTo(Duration(seconds: resume)); // media-seek
      }
      if (_speed != 1.0) {
        await ctrl.setPlaybackSpeed(_speed);
      }
      ctrl.addListener(_onTick);
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      await old?.dispose();
      setState(() {
        _controller = ctrl;
        _loading = false;
      });
      final initialSec = ctrl.value.position.inSeconds;
      _lastReportedSec = initialSec;
      widget.onPositionChanged?.call(initialSec);
    } on Object {
      await ctrl.dispose();
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _isAudio
            ? 'Audio could not load right now. Reconnect and retry, or keep reading notes offline.'
            : 'Video could not load right now. Reconnect and retry, or keep reading notes offline.';
      });
    }
  }

  void _onTick() {
    if (!mounted) return;
    final ctrl = _controller;
    if (ctrl == null) return;
    final sec = ctrl.value.position.inSeconds;
    if (sec != _lastReportedSec) {
      _lastReportedSec = sec;
      widget.onPositionChanged?.call(sec);
    }
    final delta = (sec - _lastSavedSec).abs();
    final shouldSave =
        (!ctrl.value.isPlaying && sec > 0 && delta >= 1) ||
        (ctrl.value.isPlaying && sec > 0 && delta >= 5);
    if (shouldSave) {
      _lastSavedSec = sec;
      widget.onSavePosition(sec);
    }
    setState(() {});
  }

  Future<void> _togglePlayPause(VideoPlayerController ctrl) async {
    final val = ctrl.value;
    if (val.isPlaying) {
      await ctrl.pause();
      return;
    }
    final maxMs = val.duration.inMilliseconds;
    final posMs = val.position.inMilliseconds;
    if (maxMs > 0 && posMs >= maxMs - 500) {
      await ctrl.seekTo(Duration.zero);
    }
    await ctrl.play();
  }

  Future<void> _seekMs(VideoPlayerController ctrl, int targetMs) async {
    final maxMs = ctrl.value.duration.inMilliseconds.clamp(0, 1 << 31);
    final clamped = targetMs.clamp(0, maxMs);
    await ctrl.seekTo(Duration(milliseconds: clamped)); // media-seek
  }

  Future<void> _setSpeed(VideoPlayerController ctrl, double speed) async {
    setState(() => _speed = speed);
    await ctrl.setPlaybackSpeed(speed);
  }

  String _resolveStreamUrl(String raw) {
    if (raw.isEmpty) return '';
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    final origin = Uri.parse(AppConstants.apiBaseUrl).origin;
    return raw.startsWith('/') ? '$origin$raw' : '$origin/$raw';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return _MediaLoadingCard(isAudio: _isAudio);
    }

    if (_error != null || _controller == null) {
      return _MediaFallbackCard(
        isAudio: _isAudio,
        message: _error ?? 'Media is unavailable offline right now.',
        onRetry: () => unawaited(_initPlayback()),
      );
    }

    final ctrl = _controller!;
    final val = ctrl.value;
    final maxMs = val.duration.inMilliseconds.clamp(1, 1 << 31);
    final posMs = val.position.inMilliseconds.clamp(0, maxMs);

    if (_isAudio) {
      return LessonAudioCard(
        title: widget.title,
        category: widget.category,
        isPlaying: val.isPlaying,
        posMs: posMs,
        maxMs: val.duration.inMilliseconds,
        speed: _speed,
        onTogglePlay: () => unawaited(_togglePlayPause(ctrl)),
        onSeekMs: (ms) => unawaited(_seekMs(ctrl, ms)),
        onSelectSpeed: (s) => unawaited(_setSpeed(ctrl, s)),
      );
    }

    return _VideoDeckCard(
      controller: ctrl,
      posMs: posMs,
      maxMs: maxMs,
      speed: _speed,
      onTogglePlay: () => unawaited(_togglePlayPause(ctrl)),
      onSeekMs: (ms) => unawaited(_seekMs(ctrl, ms)),
      onSelectSpeed: (s) => unawaited(_setSpeed(ctrl, s)),
    );
  }
}

class _VideoDeckCard extends StatelessWidget {
  const _VideoDeckCard({
    required this.controller,
    required this.posMs,
    required this.maxMs,
    required this.speed,
    required this.onTogglePlay,
    required this.onSeekMs,
    required this.onSelectSpeed,
  });

  final VideoPlayerController controller;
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
    final val = controller.value;
    final atEnd = val.duration.inMilliseconds > 0 && posMs >= maxMs - 500;
    final ratio = val.aspectRatio > 0 ? val.aspectRatio : 16 / 9;

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: colors.surface,
        shape: shapes.cardShape(side: BorderSide(color: colors.border)),
      ),
      child: ClipRRect(
        borderRadius: shapes.cardRadius,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Semantics(
              button: true,
              label: val.isPlaying
                  ? 'Pause video'
                  : (atEnd ? 'Replay video from start' : 'Play video'),
              child: GestureDetector(
                onTap: onTogglePlay,
                child: AspectRatio(
                  aspectRatio: ratio,
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      VideoPlayer(controller),
                      if (!val.isPlaying)
                        Container(
                          width: 64,
                          height: 64,
                          decoration: ShapeDecoration(
                            color: colors.heroSurface.withValues(alpha: 0.88),
                            shape: shapes.pillShape(
                              side: BorderSide(color: colors.onHero, width: 1.5),
                            ),
                          ),
                          child: ExcludeSemantics(
                            child: Icon(
                              atEnd
                                  ? Icons.replay_rounded
                                  : Icons.play_arrow_rounded,
                              color: colors.onHero,
                              size: 36,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                spacing.md,
                spacing.xs,
                spacing.md,
                spacing.sm,
              ),
              child: Column(
                children: <Widget>[
                  Slider(
                    value: posMs.toDouble(),
                    max: maxMs.toDouble(),
                    onChanged: (v) => onSeekMs(v.round()),
                  ),
                  Row(
                    children: <Widget>[
                      IconButton(
                        tooltip: 'Back 10 seconds',
                        constraints: BoxConstraints(
                          minWidth: spacing.touchTarget,
                          minHeight: spacing.touchTarget,
                        ),
                        onPressed: () => onSeekMs(posMs - 10000),
                        icon: const Icon(Icons.replay_10_rounded),
                      ),
                      IconButton.filled(
                        tooltip: val.isPlaying
                            ? 'Pause video'
                            : (atEnd ? 'Replay from start' : 'Play video'),
                        constraints: BoxConstraints(
                          minWidth: spacing.touchTarget,
                          minHeight: spacing.touchTarget,
                        ),
                        onPressed: onTogglePlay,
                        style: IconButton.styleFrom(
                          backgroundColor: colors.primary,
                          foregroundColor: colors.onPrimary,
                        ),
                        icon: Icon(
                          val.isPlaying
                              ? Icons.pause_rounded
                              : (atEnd
                                    ? Icons.replay_rounded
                                    : Icons.play_arrow_rounded),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Forward 10 seconds',
                        constraints: BoxConstraints(
                          minWidth: spacing.touchTarget,
                          minHeight: spacing.touchTarget,
                        ),
                        onPressed: () => onSeekMs(posMs + 10000),
                        icon: const Icon(Icons.forward_10_rounded),
                      ),
                      const Spacer(),
                      PlaybackSpeedButton(
                        speed: speed,
                        onSelected: onSelectSpeed,
                      ),
                    ],
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: spacing.sm),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          formatMediaTime(val.position),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: colors.inkPrimary,
                                fontFeatures: AppTypography.tabularFigures,
                              ),
                        ),
                        Text(
                          formatMediaTime(val.duration),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                fontFeatures: AppTypography.tabularFigures,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MediaLoadingCard extends StatelessWidget {
  const _MediaLoadingCard({required this.isAudio});

  final bool isAudio;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final body = Center(
      child: Padding(
        padding: EdgeInsets.all(spacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const CircularProgressIndicator(),
            SizedBox(height: spacing.md),
            Text(
              isAudio ? 'Loading audio studio…' : 'Loading video lesson…',
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: colors.inkSecondary),
            ),
          ],
        ),
      ),
    );

    final card = DecoratedBox(
      decoration: ShapeDecoration(
        color: colors.surfaceMuted,
        shape: shapes.cardShape(side: BorderSide(color: colors.border)),
      ),
      child: body,
    );

    return Semantics(
      label: isAudio ? 'Loading audio lesson' : 'Loading video lesson',
      child: isAudio
          ? ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 204),
              child: card,
            )
          : AspectRatio(aspectRatio: 16 / 9, child: card),
    );
  }
}

class _MediaFallbackCard extends StatelessWidget {
  const _MediaFallbackCard({
    required this.isAudio,
    required this.message,
    required this.onRetry,
  });

  final bool isAudio;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: EdgeInsets.all(spacing.xl),
      decoration: ShapeDecoration(
        color: colors.surfaceMuted,
        shape: shapes.cardShape(side: BorderSide(color: colors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 56,
            height: 56,
            decoration: ShapeDecoration(
              color: colors.surface,
              shape: shapes.pillShape(side: BorderSide(color: colors.border)),
            ),
            child: ExcludeSemantics(
              child: Icon(
                isAudio
                    ? Icons.headset_off_outlined
                    : Icons.videocam_off_outlined,
                size: 28,
                color: colors.inkSecondary,
              ),
            ),
          ),
          SizedBox(height: spacing.md),
          Text(
            isAudio ? 'Audio unavailable offline' : 'Video unavailable offline',
            style: textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          SizedBox(height: spacing.xs),
          Text(
            message,
            style: textTheme.bodyMedium?.copyWith(color: colors.inkSecondary),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: spacing.lg),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const ExcludeSemantics(child: Icon(Icons.refresh_rounded)),
            label: const Text('Retry media'),
          ),
        ],
      ),
    );
  }
}
