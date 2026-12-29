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

/// Streams a lesson video/audio from `GET /lessons/{id}/playback` with resume
/// position, seek controls, HLS preference, and honest offline fallback.
class LessonVideoPlayer extends ConsumerStatefulWidget {
  const LessonVideoPlayer({
    super.key,
    required this.lessonId,
    required this.initialResumeSeconds,
    required this.onSavePosition,
  });

  final String lessonId;
  final int initialResumeSeconds;
  final ValueChanged<int> onSavePosition;

  @override
  ConsumerState<LessonVideoPlayer> createState() => _LessonVideoPlayerState();
}

class _LessonVideoPlayerState extends ConsumerState<LessonVideoPlayer> {
  VideoPlayerController? _controller;
  bool _loading = true;
  String? _error;
  int _lastSavedSec = 0;

  @override
  void initState() {
    super.initState();
    _lastSavedSec = widget.initialResumeSeconds;
    unawaited(_initPlayback());
  }

  @override
  void dispose() {
    final pos = _controller?.value.position.inSeconds ?? _lastSavedSec;
    if (pos > 0 && pos != _lastSavedSec) {
      widget.onSavePosition(pos);
    }
    unawaited(_controller?.dispose());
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
        await _mountController(value);
    }
  }

  Future<void> _mountController(LessonPlayback playback) async {
    final resolvedUrl = _resolveStreamUrl(playback.preferredStreamUrl);
    if (resolvedUrl.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'No playable video link returned for this lesson.';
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
      if (resume > 0 && ctrl.value.duration.inSeconds > resume) {
        await ctrl.seekTo(Duration(seconds: resume)); // media-seek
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
    } on Object {
      await ctrl.dispose();
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Video could not load right now. Tap Retry or read notes offline.';
      });
    }
  }

  void _onTick() {
    if (!mounted) return;
    final ctrl = _controller;
    if (ctrl == null) return;
    final sec = ctrl.value.position.inSeconds;
    if (!ctrl.value.isPlaying && sec > 0 && (sec - _lastSavedSec).abs() >= 3) {
      _lastSavedSec = sec;
      widget.onSavePosition(sec);
    }
    setState(() {});
  }

  String _resolveStreamUrl(String raw) {
    if (raw.isEmpty) return '';
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    final origin = Uri.parse(AppConstants.apiBaseUrl).origin;
    return raw.startsWith('/') ? '$origin$raw' : '$origin/$raw';
  }

  String _fmt(Duration d) {
    final total = d.inSeconds;
    final m = (total ~/ 60).toString().padLeft(2, '0');
    final s = (total % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);

    if (_loading) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: colors.surfaceMuted,
            shape: shapes.cardShape(side: BorderSide(color: colors.border)),
          ),
          child: const Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_error != null || _controller == null) {
      return Container(
        padding: EdgeInsets.all(spacing.lg),
        decoration: ShapeDecoration(
          color: colors.surfaceMuted,
          shape: shapes.cardShape(side: BorderSide(color: colors.border)),
        ),
        child: Column(
          children: <Widget>[
            Icon(Icons.videocam_off_outlined, size: 36, color: colors.inkSecondary),
            SizedBox(height: spacing.sm),
            Text(_error ?? 'Video unavailable offline.', textAlign: TextAlign.center),
            SizedBox(height: spacing.md),
            OutlinedButton.icon(
              onPressed: () => unawaited(_initPlayback()),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry video'),
            ),
          ],
        ),
      );
    }

    final ctrl = _controller!;
    final val = ctrl.value;
    final maxMs = val.duration.inMilliseconds.clamp(1, 1 << 31);
    final posMs = val.position.inMilliseconds.clamp(0, maxMs);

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
            AspectRatio(
              aspectRatio: val.aspectRatio > 0 ? val.aspectRatio : 16 / 9,
              child: VideoPlayer(ctrl),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: spacing.md,
                vertical: spacing.xs,
              ),
              child: Column(
                children: <Widget>[
                  Slider(
                    value: posMs.toDouble(),
                    max: maxMs.toDouble(),
                    onChanged: (v) =>
                        unawaited(ctrl.seekTo(Duration(milliseconds: v.round()))), // media-seek
                  ),
                  Row(
                    children: <Widget>[
                      IconButton(
                        tooltip: 'Back 10 seconds',
                        onPressed: () => unawaited(
                          ctrl.seekTo(
                            Duration(milliseconds: (posMs - 10000).clamp(0, maxMs)), // media-seek
                          ),
                        ),
                        icon: const Icon(Icons.replay_10_rounded),
                      ),
                      IconButton.filled(
                        tooltip: val.isPlaying ? 'Pause' : 'Play',
                        onPressed: () => unawaited(
                          val.isPlaying ? ctrl.pause() : ctrl.play(),
                        ),
                        icon: Icon(
                          val.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Forward 10 seconds',
                        onPressed: () => unawaited(
                          ctrl.seekTo(
                            Duration(milliseconds: (posMs + 10000).clamp(0, maxMs)), // media-seek
                          ),
                        ),
                        icon: const Icon(Icons.forward_10_rounded),
                      ),
                      const Spacer(),
                      Text(
                        '${_fmt(val.position)} / ${_fmt(val.duration)}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontFeatures: AppTypography.tabularFigures,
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
    );
  }
}
