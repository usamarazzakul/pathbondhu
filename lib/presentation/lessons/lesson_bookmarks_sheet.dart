import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../domain/entities/progress.dart';
import 'lesson_audio_card.dart';

/// Opens a calm bottom sheet showing saved timestamped bookmarks for a video.
Future<void> showVideoBookmarksSheet({
  required BuildContext context,
  required List<NoteEntity> bookmarks,
  required ValueChanged<int> onSeekSeconds,
  required int currentSeconds,
  VoidCallback? onAddCurrent,
  ValueChanged<NoteEntity>? onDeleteBookmark,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.of(context).surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: AppShapes.of(context).heroRadius.topLeft,
      ),
    ),
    builder: (sheetContext) => _VideoBookmarksSheet(
      bookmarks: bookmarks,
      currentSeconds: currentSeconds,
      onSeekSeconds: (sec) {
        Navigator.of(sheetContext).pop();
        onSeekSeconds(sec);
      },
      onAddCurrent: onAddCurrent == null
          ? null
          : () {
              Navigator.of(sheetContext).pop();
              onAddCurrent();
            },
      onDeleteBookmark: onDeleteBookmark == null
          ? null
          : (note) {
              Navigator.of(sheetContext).pop();
              onDeleteBookmark(note);
            },
    ),
  );
}

class _VideoBookmarksSheet extends StatelessWidget {
  const _VideoBookmarksSheet({
    required this.bookmarks,
    required this.currentSeconds,
    required this.onSeekSeconds,
    this.onAddCurrent,
    this.onDeleteBookmark,
  });

  final List<NoteEntity> bookmarks;
  final int currentSeconds;
  final ValueChanged<int> onSeekSeconds;
  final VoidCallback? onAddCurrent;
  final ValueChanged<NoteEntity>? onDeleteBookmark;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;
    final currentLabel = formatMediaSeconds(currentSeconds);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          spacing.lg,
          spacing.md,
          spacing.lg,
          spacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: ShapeDecoration(
                  color: colors.border,
                  shape: shapes.pillShape(),
                ),
              ),
            ),
            SizedBox(height: spacing.md),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Video bookmarks (${bookmarks.length})',
                    style: textTheme.titleLarge,
                  ),
                ),
                if (onAddCurrent != null)
                  TextButton.icon(
                    onPressed: onAddCurrent,
                    icon: const ExcludeSemantics(
                      child: Icon(Icons.bookmark_add_outlined, size: 18),
                    ),
                    label: Text(
                      'Add $currentLabel',
                      style: textTheme.labelLarge?.copyWith(
                        fontFeatures: AppTypography.tabularFigures,
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: spacing.sm),
            if (bookmarks.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: spacing.xl),
                child: Text(
                  'No bookmarks in this video yet. Tap the bookmark icon while watching to save a spot.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.inkSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              )
            else
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.45,
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: bookmarks.length,
                  separatorBuilder: (_, _) =>
                      Divider(height: 1, color: colors.border),
                  itemBuilder: (context, index) {
                    final item = bookmarks[index];
                    final sec = item.atSeconds ?? 0;
                    final stamp = formatMediaSeconds(sec);
                    return Semantics(
                      button: true,
                      label: 'Jump to $stamp: ${item.body}',
                      child: ListTile(
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: spacing.xs,
                          vertical: spacing.xs / 2,
                        ),
                        leading: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: spacing.sm + 2,
                            vertical: spacing.xs,
                          ),
                          decoration: ShapeDecoration(
                            color: colors.accentSoft,
                            shape: shapes.pillShape(),
                          ),
                          child: Text(
                            stamp,
                            style: textTheme.labelMedium?.copyWith(
                              color: colors.accent,
                              fontWeight: FontWeight.w700,
                              fontFeatures: AppTypography.tabularFigures,
                            ),
                          ),
                        ),
                        title: Text(
                          item.body,
                          style: textTheme.bodyMedium,
                        ),
                        onTap: () => onSeekSeconds(sec),
                        trailing: onDeleteBookmark == null
                            ? ExcludeSemantics(
                                child: Icon(
                                  Icons.play_arrow_rounded,
                                  color: colors.primary,
                                ),
                              )
                            : IconButton(
                                tooltip: 'Remove bookmark at $stamp',
                                constraints: BoxConstraints(
                                  minWidth: spacing.touchTarget,
                                  minHeight: spacing.touchTarget,
                                ),
                                onPressed: () => onDeleteBookmark!(item),
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 20,
                                  color: colors.inkSecondary,
                                ),
                              ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
