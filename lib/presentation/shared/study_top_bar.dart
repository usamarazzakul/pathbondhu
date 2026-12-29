import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';

/// Bespoke Daylight Study top bar with circular back control and optional subtitle.
class StudyTopBar extends StatelessWidget implements PreferredSizeWidget {
  const StudyTopBar({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions = const <Widget>[],
    this.showBack = true,
    this.onBack,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;
  final bool showBack;
  final VoidCallback? onBack;

  @override
  Size get preferredSize => const Size.fromHeight(68);

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      bottom: false,
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: EdgeInsets.symmetric(
          horizontal: spacing.md,
          vertical: spacing.sm,
        ),
        decoration: BoxDecoration(
          color: colors.canvas,
          border: Border(bottom: BorderSide(color: colors.border)),
        ),
        child: Row(
          children: <Widget>[
            if (leading != null) ...<Widget>[
              leading!,
              SizedBox(width: spacing.sm),
            ] else if (showBack && context.canPop()) ...<Widget>[
              StudyCircleIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Back',
                onPressed: onBack ?? () => context.pop(),
              ),
              SizedBox(width: spacing.md),
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(title, style: textTheme.titleLarge),
                  if (subtitle != null && subtitle!.isNotEmpty)
                    Text(subtitle!, style: textTheme.bodySmall),
                ],
              ),
            ),
            for (final action in actions) ...<Widget>[
              SizedBox(width: spacing.xs),
              action,
            ],
          ],
        ),
      ),
    );
  }
}

/// Hairline-bordered 48dp circular icon action used across custom app bars.
class StudyCircleIconButton extends StatelessWidget {
  const StudyCircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);

    return Semantics(
      button: true,
      label: badgeCount > 0 ? '$tooltip, $badgeCount unread' : tooltip,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: colors.surface,
          shape: shapes.pillShape(side: BorderSide(color: colors.border)),
          child: InkWell(
            onTap: onPressed,
            customBorder: shapes.pillShape(),
            child: SizedBox(
              width: spacing.touchTarget,
              height: spacing.touchTarget,
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  ExcludeSemantics(
                    child: Icon(icon, size: 22, color: colors.inkPrimary),
                  ),
                  if (badgeCount > 0)
                    Positioned(
                      top: 9,
                      right: 9,
                      child: ExcludeSemantics(
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: ShapeDecoration(
                            color: colors.accent,
                            shape: shapes.pillShape(
                              side: BorderSide(color: colors.surface, width: 1.5),
                            ),
                          ),
                        ),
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
