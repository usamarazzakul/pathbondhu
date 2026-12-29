/// Pure Dart user entity mirroring the LMS API `User` schema.
final class UserEntity {
  const UserEntity({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String email;
  final String role;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
}

/// Authenticated session metadata held in memory (tokens live in secure storage).
final class AuthSession {
  const AuthSession({
    required this.user,
    required this.sessionId,
    required this.accessTokenExpiresAt,
  });

  final UserEntity user;
  final String sessionId;
  final DateTime accessTokenExpiresAt;
}
