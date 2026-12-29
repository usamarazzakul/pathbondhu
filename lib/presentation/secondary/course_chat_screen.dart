import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_typography.dart';
import '../../core/errors/error_mapper.dart';
import '../../core/network/ws_frame.dart';
import '../../data/models/learning_dto.dart';
import '../shared/state_views.dart';
import '../shared/study_top_bar.dart';
import '../state/app_providers.dart';
import '../state/auth_notifier.dart';

/// Live course discussion room powered by REST history and WebSocket refreshes.
class CourseChatScreen extends ConsumerStatefulWidget {
  const CourseChatScreen({super.key, required this.courseId});

  final String courseId;

  @override
  ConsumerState<CourseChatScreen> createState() => _CourseChatScreenState();
}

class _CourseChatScreenState extends ConsumerState<CourseChatScreen> {
  final TextEditingController _composerCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  StreamSubscription<WsFrame>? _wsSub;
  List<_ChatMessage> _messages = const <_ChatMessage>[];
  bool _loading = true;
  bool _sending = false;
  Object? _error;
  String? _sendError;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    _wsSub = ref.read(wsClientProvider).frames.listen(_onWsFrame);
  }

  @override
  void dispose() {
    unawaited(_wsSub?.cancel());
    _composerCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onWsFrame(WsFrame frame) {
    if (frame.type != 'message.created' && frame.type != 'message.deleted') {
      return;
    }
    final payloadCourseId = frame.data['courseId']?.toString() ??
        LearningDto.asMap(frame.data['message'])['courseId']?.toString();
    if (payloadCourseId == null ||
        payloadCourseId.isEmpty ||
        payloadCourseId == widget.courseId) {
      unawaited(_load(silent: true));
    }
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = _messages.isEmpty;
        _error = null;
      });
    }
    try {
      final res = await ref
          .read(apiDioProvider)
          .get<dynamic>('/courses/${widget.courseId}/messages');
      final list = LearningDto.asMapList(LearningDto.asMap(res.data)['data']);
      final messages = list
          .map(_ChatMessage.fromJson)
          .where((m) => m.id.isNotEmpty)
          .toList(growable: false)
        ..sort((a, b) {
          final seqCmp = a.seq.compareTo(b.seq);
          if (seqCmp != 0) return seqCmp;
          final aMs = a.createdAt?.millisecondsSinceEpoch ?? 0;
          final bMs = b.createdAt?.millisecondsSinceEpoch ?? 0;
          return aMs.compareTo(bMs);
        });
      if (!mounted) return;
      setState(() {
        _messages = messages;
        _loading = false;
        _error = null;
      });
    } on DioException catch (e) {
      if (!mounted || silent) return;
      setState(() {
        _error = ErrorMapper.fromDio(e);
        _loading = false;
      });
    } on Object catch (e) {
      if (!mounted || silent) return;
      setState(() {
        _error = ErrorMapper.fromException(e);
        _loading = false;
      });
    }
  }

  Future<void> _send() async {
    final text = _composerCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() {
      _sending = true;
      _sendError = null;
    });
    try {
      await ref.read(apiDioProvider).post<dynamic>(
        '/courses/${widget.courseId}/messages',
        data: <String, dynamic>{'body': text},
      );
      if (!mounted) return;
      _composerCtrl.clear();
      await _load(silent: true);
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() => _sendError = ErrorMapper.fromDio(e).message);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _sendError = ErrorMapper.fromException(e).message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final currentUserId = ref.watch(authProvider).value?.id;

    return Scaffold(
      backgroundColor: colors.canvas,
      appBar: StudyTopBar(
        title: 'Course Chat',
        subtitle: _loading || _error != null
            ? null
            : '${_messages.length} messages',
      ),
      body: Column(
        children: <Widget>[
          Expanded(
            child: _ChatBody(
              loading: _loading,
              error: _error,
              messages: _messages,
              currentUserId: currentUserId,
              scrollController: _scrollCtrl,
              onRetry: _load,
              onRefresh: _load,
            ),
          ),
          _ChatComposer(
            controller: _composerCtrl,
            sending: _sending,
            errorText: _sendError,
            onSend: _send,
          ),
        ],
      ),
    );
  }
}

final class _ChatMessage {
  const _ChatMessage({
    required this.id,
    required this.seq,
    required this.clientId,
    required this.courseId,
    required this.userId,
    required this.userName,
    required this.body,
    this.createdAt,
  });

  final String id;
  final int seq;
  final String clientId;
  final String courseId;
  final String userId;
  final String userName;
  final String body;
  final DateTime? createdAt;

  factory _ChatMessage.fromJson(Map<String, dynamic> json) => _ChatMessage(
    id: json['id']?.toString() ?? '',
    seq: (json['seq'] as num?)?.toInt() ?? 0,
    clientId: json['clientId']?.toString() ?? '',
    courseId: json['courseId']?.toString() ?? '',
    userId: json['userId']?.toString() ?? '',
    userName: json['userName']?.toString() ?? 'Classmate',
    body: json['body']?.toString() ?? '',
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
  );
}

class _ChatBody extends StatelessWidget {
  const _ChatBody({
    required this.loading,
    required this.error,
    required this.messages,
    required this.currentUserId,
    required this.scrollController,
    required this.onRetry,
    required this.onRefresh,
  });

  final bool loading;
  final Object? error;
  final List<_ChatMessage> messages;
  final String? currentUserId;
  final ScrollController scrollController;
  final VoidCallback onRetry;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final spacing = AppSpacing.of(context);
    if (loading) return const StateSkeletonList(itemCount: 4);
    if (error != null) return StateErrorView(error: error!, onRetry: onRetry);
    if (messages.isEmpty) {
      return const StateEmptyView(
        icon: Icons.forum_outlined,
        title: 'Start the conversation',
        message: 'Ask a question or share a study tip with classmates.',
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: RefreshIndicator(
          onRefresh: onRefresh,
          child: ListView.separated(
            controller: scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.all(spacing.lg),
            itemCount: messages.length,
            separatorBuilder: (_, _) => SizedBox(height: spacing.sm),
            itemBuilder: (_, index) {
              final msg = messages[index];
              final isMine = currentUserId != null && currentUserId == msg.userId;
              return _ChatBubble(message: msg, isMine: isMine);
            },
          ),
        ),
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.message, required this.isMine});

  final _ChatMessage message;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;
    final sender = isMine ? 'You' : message.userName;
    final time = message.createdAt == null
        ? null
        : DateFormat.Hm().format(message.createdAt!.toLocal());

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Semantics(
          label: '$sender${time == null ? '' : ' at $time'}: ${message.body}',
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: spacing.md,
              vertical: spacing.sm + 2,
            ),
            decoration: ShapeDecoration(
              color: isMine ? colors.primarySoft : colors.surface,
              shape: shapes.cardShape(
                side: isMine
                    ? BorderSide.none
                    : BorderSide(color: colors.border),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        sender,
                        style: textTheme.labelSmall?.copyWith(
                          color: isMine ? colors.primary : colors.inkSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (time != null) ...<Widget>[
                      SizedBox(width: spacing.sm),
                      Text(
                        time,
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.inkSecondary,
                          fontFeatures: AppTypography.tabularFigures,
                        ),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: spacing.xs),
                Text(
                  message.body,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.inkPrimary,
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

class _ChatComposer extends StatelessWidget {
  const _ChatComposer({
    required this.controller,
    required this.sending,
    required this.onSend,
    this.errorText,
  });

  final TextEditingController controller;
  final bool sending;
  final String? errorText;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spacing = AppSpacing.of(context);
    final shapes = AppShapes.of(context);
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            spacing.md,
            spacing.sm,
            spacing.md,
            spacing.sm,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (errorText != null) ...<Widget>[
                Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: spacing.md,
                      vertical: spacing.xs + 2,
                    ),
                    margin: EdgeInsets.only(bottom: spacing.sm),
                    decoration: ShapeDecoration(
                      color: colors.statusErrorSoft,
                      shape: shapes.controlShape(
                        side: BorderSide(color: colors.statusError),
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        ExcludeSemantics(
                          child: Icon(
                            Icons.cloud_off_outlined,
                            size: 16,
                            color: colors.statusError,
                          ),
                        ),
                        SizedBox(width: spacing.sm),
                        Expanded(
                          child: Text(
                            errorText!,
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.statusError,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: controller,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => onSend(),
                      decoration: InputDecoration(
                        hintText: 'Write a message...',
                        filled: true,
                        fillColor: colors.canvas,
                        border: OutlineInputBorder(
                          borderRadius: shapes.controlRadius,
                          borderSide: BorderSide(color: colors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: shapes.controlRadius,
                          borderSide: BorderSide(color: colors.border),
                        ),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: spacing.md,
                          vertical: spacing.sm + 2,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: spacing.sm),
                  Semantics(
                    button: true,
                    label: sending ? 'Sending message' : 'Send message',
                    child: Material(
                      color: colors.primary,
                      shape: shapes.pillShape(),
                      child: InkWell(
                        onTap: sending ? null : onSend,
                        customBorder: shapes.pillShape(),
                        child: SizedBox(
                          width: spacing.touchTarget,
                          height: spacing.touchTarget,
                          child: Center(
                            child: ExcludeSemantics(
                              child: Icon(
                                sending
                                    ? Icons.hourglass_top_rounded
                                    : Icons.send_rounded,
                                size: 20,
                                color: colors.onPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
