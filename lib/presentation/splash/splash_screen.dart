import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_motion.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/constants.dart';
import '../shared/brand_mark.dart';

/// Branded Daylight Study launch screen shown while `authProvider` resolves.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration.zero,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _controller.stop();
      _controller.value = 1.0;
      _started = true;
      return;
    }
    if (!_started) {
      _started = true;
      _controller.duration = AppMotion.of(context).splash;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final motion = AppMotion.of(context);
    final textTheme = Theme.of(context).textTheme;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(spacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final t = disableAnimations
                          ? 1.0
                          : motion.enterCurve.transform(_controller.value);
                      return PathBondhuMark(size: 80, progress: t);
                    },
                  ),
                  SizedBox(height: spacing.lg),
                  Text(
                    AppConstants.appName,
                    style: textTheme.headlineLarge,
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: spacing.xs),
                  Text(
                    'Keep learning, even when your connection drops.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.inkSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: spacing.xxl),
                  Semantics(
                    liveRegion: true,
                    label: 'Preparing your study space',
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (!disableAnimations) ...<Widget>[
                          SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: colors.primary,
                            ),
                          ),
                          SizedBox(height: spacing.sm),
                        ],
                        ExcludeSemantics(
                          child: Text(
                            'Checking saved session…',
                            style: textTheme.bodySmall,
                          ),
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
    );
  }
}
