import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/errors/error_mapper.dart';
import '../../data/models/learning_dto.dart';
import '../shared/state_views.dart';
import '../shared/study_top_bar.dart';
import '../state/app_providers.dart';

/// Displays student notifications with accessible unread encoding and read actions.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  List<_NotificationItem> _items = const <_NotificationItem>[];
  bool _loading = true;
  bool _markingAll = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = _items.isEmpty;
      _error = null;
    });
    try {
      final res = await ref.read(apiDioProvider).get<dynamic>('/notifications');
      final list = LearningDto.asMapList(LearningDto.asMap(res.data)['data']);
      final items = list
          .map(_NotificationItem.fromJson)
          .where((n) => n.id.isNotEmpty)
          .toList(growable: false);
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ErrorMapper.fromDio(e);
        _loading = false;
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ErrorMapper.fromException(e);
        _loading = false;
      });
    }
  }

  Future<void> _markRead(_NotificationItem item) async {
    if (!item.isUnread) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(apiDioProvider)
          .post<dynamic>('/notifications/${item.id}/read');
      if (!mounted) return;
      setState(() {
        _items = _items
            .map((n) => n.id == item.id ? n.asRead() : n)
            .toList(growable: false);
      });
    } on DioException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(ErrorMapper.fromDio(e).message)),
      );
    }
  }

  Future<void> _markAllRead() async {
    if (_markingAll) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _markingAll = true);
    try {
      await ref.read(apiDioProvider).post<dynamic>('/notifications/read-all');
      if (!mounted) return;
      setState(() {
        _items = _items.map((n) => n.asRead()).toList(growable: false);
      });
      messenger.showSnackBar(
        const SnackBar(content: Text('All notifications marked as read.')),
      );
    } on DioException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(ErrorMapper.fromDio(e).message)),
      );
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final unreadCount = _items.where((n) => n.isUnread).length;

    return Scaffold(
      backgroundColor: colors.canvas,
      appBar: StudyTopBar(
        title: 'Notifications',
        subtitle: _loading || _error != null
            ? null
            : unreadCount > 0
                ? '$unreadCount unread'
                : 'All caught up',
        actions: <Widget>[
          if (unreadCount > 0)
            TextButton(
              onPressed: _markingAll ? null : _markAllRead,
              style: TextButton.styleFrom(
                minimumSize: Size(spacing.touchTarget, spacing.touchTarget),
              ),
              child: Text(_markingAll ? 'Updating...' : 'Mark all read'),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: _NotificationsBody(
          loading: _loading,
          error: _error,
          items: _items,
          onRetry: _load,
          onRefresh: _load,
          onTapItem: _markRead,
        ),
      ),
    );
  }
}

final class _NotificationItem {
  const _NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.isUnread,
    this.createdAt,
  });

  final String id;
  final String type;
  final String title;
  final String body;
  final bool isUnread;
  final DateTime? createdAt;

  _NotificationItem asRead() => _NotificationItem(
    id: id,
    type: type,
    title: title,
    body: body,
    isUnread: false,
    createdAt: createdAt,
  );

  factory _NotificationItem.fromJson(Map<String, dynamic> json) {
    final readAt = json['readAt']?.toString();
    return _NotificationItem(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? 'general',
      title: json['title']?.toString() ?? 'Update',
      body: json['body']?.toString() ?? '',
      isUnread: readAt == null || readAt.isEmpty,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    );
  }
}

class _NotificationsBody extends StatelessWidget {
  const _NotificationsBody({
    required this.loading,
    required this.error,
    required this.items,
    required this.onRetry,
    required this.onRefresh,
    required this.onTapItem,
  });

  final bool loading;
  final Object? error;
  final List<_NotificationItem> items;
  final VoidCallback onRetry;
  final Future<void> Function() onRefresh;
  final ValueChanged<_NotificationItem> onTapItem;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    if (loading) return const StateSkeletonList(itemCount: 4);
    if (error != null) return StateErrorView(error: error!, onRetry: onRetry);
    if (items.isEmpty) {
      return const StateEmptyView(
        icon: Icons.notifications_none_rounded,
        title: 'All caught up',
        message: 'Updates about your courses and discussions will appear here.',
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: RefreshIndicator(
          onRefresh: onRefresh,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.all(spacing.lg),
            itemCount: items.length,
            separatorBuilder: (_, _) => SizedBox(height: spacing.md),
            itemBuilder: (_, index) => _NotificationCard(
              item: items[index],
              onTap: () => onTapItem(items[index]),
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.item, required this.onTap});

  final _NotificationItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;
    final dateLabel = item.createdAt == null
        ? null
        : DateFormat.MMMd().add_Hm().format(item.createdAt!.toLocal());

    return Semantics(
      button: item.isUnread,
      label: '${item.isUnread ? 'Unread. ' : ''}${item.title}. ${item.body}',
      child: Material(
        color: colors.surface,
        shape: shapes.cardShape(
          side: BorderSide(
            color: item.isUnread ? colors.primary : colors.border,
          ),
        ),
        child: InkWell(
          onTap: item.isUnread ? onTap : null,
          customBorder: shapes.cardShape(),
          child: Padding(
            padding: EdgeInsets.all(spacing.lg),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: EdgeInsets.only(top: spacing.xs),
                  child: ExcludeSemantics(
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: ShapeDecoration(
                        color: item.isUnread
                            ? colors.accent
                            : colors.surfaceMuted,
                        shape: shapes.pillShape(),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: spacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: spacing.sm,
                        runSpacing: spacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            item.title,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: item.isUnread
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                          if (item.isUnread)
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: spacing.sm,
                                vertical: spacing.xs / 2,
                              ),
                              decoration: ShapeDecoration(
                                color: colors.accentSoft,
                                shape: shapes.pillShape(),
                              ),
                              child: Text(
                                'Unread',
                                style: textTheme.labelSmall?.copyWith(
                                  color: colors.inkPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (item.body.isNotEmpty) ...<Widget>[
                        SizedBox(height: spacing.xs),
                        Text(
                          item.body,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.inkSecondary,
                          ),
                        ),
                      ],
                      if (dateLabel != null) ...<Widget>[
                        SizedBox(height: spacing.sm),
                        Text(dateLabel, style: textTheme.bodySmall),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
