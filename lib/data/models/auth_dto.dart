import '../../core/storage/token_store.dart';
import '../../domain/entities/user.dart';

/// Maps LMS API `User`, `AuthResult`, and `TokenPair` JSON payloads.
abstract final class AuthDto {
  static UserEntity parseUser(Map<String, dynamic> json) => UserEntity(
    id: _str(json['id']),
    name: _str(json['name']),
    email: _str(json['email']),
    role: _str(json['role'], fallback: 'student'),
    isActive: json['isActive'] as bool? ?? true,
    createdAt: _parseDate(json['createdAt']),
    updatedAt: _parseDate(json['updatedAt']),
  );

  static Map<String, dynamic> userToJson(UserEntity user) => <String, dynamic>{
    'id': user.id,
    'name': user.name,
    'email': user.email,
    'role': user.role,
    'isActive': user.isActive,
    'createdAt': user.createdAt.toUtc().toIso8601String(),
    'updatedAt': user.updatedAt.toUtc().toIso8601String(),
  };

  static (AuthSession session, StoredTokens tokens) parseAuthResult(
    Map<String, dynamic> json,
  ) {
    final user = parseUser(_asMap(json['user']));
    final expiresAt = _str(json['accessTokenExpiresAt']);
    final sessionId = _str(json['sessionId']);
    final tokens = StoredTokens(
      accessToken: _str(json['accessToken']),
      refreshToken: _str(json['refreshToken']),
      accessTokenExpiresAt: expiresAt.isEmpty ? null : expiresAt,
      sessionId: sessionId.isEmpty ? null : sessionId,
    );
    final session = AuthSession(
      user: user,
      sessionId: sessionId,
      accessTokenExpiresAt: _parseDate(expiresAt),
    );
    return (session, tokens);
  }

  static StoredTokens parseTokenPair(Map<String, dynamic> json) {
    final expiresAt = _str(json['accessTokenExpiresAt']);
    final sessionId = _str(json['sessionId']);
    return StoredTokens(
      accessToken: _str(json['accessToken']),
      refreshToken: _str(json['refreshToken']),
      accessTokenExpiresAt: expiresAt.isEmpty ? null : expiresAt,
      sessionId: sessionId.isEmpty ? null : sessionId,
    );
  }

  static Map<String, dynamic> _asMap(Object? raw) => raw is Map<Object?, Object?>
      ? raw.map((k, v) => MapEntry(k.toString(), v))
      : <String, dynamic>{};

  static String _str(Object? v, {String fallback = ''}) =>
      v?.toString() ?? fallback;

  static DateTime _parseDate(Object? v) =>
      DateTime.tryParse(v?.toString() ?? '')?.toUtc() ??
      DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
}
