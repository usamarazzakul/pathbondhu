import 'dart:async';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../constants.dart';
import 'backoff.dart';
import 'ws_frame.dart';

/// Manages WebSocket auth, heartbeat pings, backoff reconnect, and close codes.
/// Never blocks the UI; failures degrade silently to REST/cache.
final class WsClient {
  WsClient({
    required this.readToken,
    required this.onRefreshToken,
    required this.onSessionRevoked,
    this.url = AppConstants.wsUrl,
  });

  final Future<String?> Function() readToken;
  final Future<String?> Function() onRefreshToken;
  final void Function() onSessionRevoked;
  final String url;

  final StreamController<WsFrame> _frames = StreamController<WsFrame>.broadcast();
  final StreamController<WsStatus> _statuses =
      StreamController<WsStatus>.broadcast();

  Stream<WsFrame> get frames => _frames.stream;
  Stream<WsStatus> get statuses => _statuses.stream;
  WsStatus get status => _status;

  WsStatus _status = WsStatus.disconnected;
  WebSocketChannel? _channel;
  StreamSubscription<Object?>? _sub;
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;
  int _attempt = 0;
  bool _disposed = false;
  bool _manuallyClosed = false;

  void _emitStatus(WsStatus next) {
    _status = next;
    if (!_statuses.isClosed) _statuses.add(next);
  }

  Future<void> connect() async {
    if (_disposed) return;
    _manuallyClosed = false;
    _reconnectTimer?.cancel();
    final token = await readToken();
    if (token == null || token.isEmpty) {
      _emitStatus(WsStatus.disconnected);
      return;
    }
    _emitStatus(WsStatus.connecting);
    try {
      final channel = WebSocketChannel.connect(Uri.parse(url));
      _channel = channel;
      _sub = channel.stream.listen(
        _handleMessage,
        onError: (_) => _scheduleReconnect(),
        onDone: () => _handleClose(channel.closeCode),
      );
      sendFrame(WsFrame(type: 'auth', data: <String, dynamic>{'token': token}));
      _startHeartbeat();
    } on Object {
      _scheduleReconnect();
    }
  }

  void sendFrame(WsFrame frame) {
    _channel?.sink.add(frame.encode());
  }

  void sendAuthRefresh(String freshToken) {
    sendFrame(WsFrame(type: 'auth', data: <String, dynamic>{'token': freshToken}));
  }

  void _handleMessage(Object? raw) {
    final frame = WsFrame.tryParse(raw);
    if (frame == null) return;
    if (frame.type == 'auth.ok') {
      _attempt = 0;
      _emitStatus(WsStatus.authenticated);
    }
    if (!_frames.isClosed) _frames.add(frame);
  }

  void _handleClose(int? code) {
    _heartbeatTimer?.cancel();
    if (_disposed || _manuallyClosed) return;
    if (code == AppConstants.wsCloseSessionRevoked) {
      _emitStatus(WsStatus.revoked);
      onSessionRevoked();
      return;
    }
    if (code == AppConstants.wsCloseAuthFailed) {
      unawaited(
        onRefreshToken().then((fresh) {
          if (fresh != null && fresh.isNotEmpty) {
            unawaited(connect());
          } else {
            _emitStatus(WsStatus.revoked);
            onSessionRevoked();
          }
        }),
      );
      return;
    }
    _scheduleReconnect();
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(
      const Duration(milliseconds: AppConstants.wsHeartbeatMs),
      (_) => sendFrame(const WsFrame(type: 'ping')),
    );
  }

  void _scheduleReconnect() {
    _heartbeatTimer?.cancel();
    if (_disposed || _manuallyClosed) return;
    _emitStatus(WsStatus.disconnected);
    final delay = Backoff.compute(_attempt++);
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(delay, () => unawaited(connect()));
  }

  Future<void> disconnect() async {
    _manuallyClosed = true;
    _heartbeatTimer?.cancel();
    _reconnectTimer?.cancel();
    await _sub?.cancel();
    await _channel?.sink.close();
    _channel = null;
    _emitStatus(WsStatus.disconnected);
  }

  Future<void> dispose() async {
    _disposed = true;
    await disconnect();
    await _frames.close();
    await _statuses.close();
  }
}
