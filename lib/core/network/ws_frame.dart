import 'dart:convert';

/// Connection state exposed to Sync Diagnostics UI.
enum WsStatus { disconnected, connecting, authenticated, revoked }

/// Typed JSON envelope exchanged with `wss://jobs-task-api.bornocode.com/ws`.
final class WsFrame {
  const WsFrame({
    required this.type,
    this.data = const <String, dynamic>{},
    this.requestId,
  });

  final String type;
  final Map<String, dynamic> data;
  final String? requestId;

  String encode() => jsonEncode(<String, dynamic>{
    'type': type,
    'data': data,
    if (requestId != null) 'requestId': requestId,
  });

  static WsFrame? tryParse(Object? raw) {
    if (raw is! String) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<Object?, Object?>) return null;
      final type = decoded['type']?.toString();
      if (type == null || type.isEmpty) return null;
      final rawData = decoded['data'];
      final mapData = rawData is Map<Object?, Object?>
          ? rawData.map((k, v) => MapEntry(k.toString(), v))
          : <String, dynamic>{};
      return WsFrame(
        type: type,
        data: mapData,
        requestId: decoded['requestId']?.toString(),
      );
    } on FormatException {
      return null;
    }
  }
}
