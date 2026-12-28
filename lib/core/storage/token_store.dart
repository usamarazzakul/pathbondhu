import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants.dart';

/// Immutable session tokens persisted securely on device.
final class StoredTokens {
  const StoredTokens({
    required this.accessToken,
    required this.refreshToken,
    this.accessTokenExpiresAt,
    this.sessionId,
  });

  final String accessToken;
  final String refreshToken;
  final String? accessTokenExpiresAt;
  final String? sessionId;
}

/// Abstract token storage seam so tests can substitute an in-memory fake.
abstract interface class TokenStore {
  Future<StoredTokens?> readTokens();
  Future<void> saveTokens(StoredTokens tokens);
  Future<void> clear();
}

final class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<StoredTokens?> readTokens() async {
    final access = await _storage.read(key: AppConstants.keyAccessToken);
    final refresh = await _storage.read(key: AppConstants.keyRefreshToken);
    if (access == null || access.isEmpty || refresh == null || refresh.isEmpty) {
      return null;
    }
    final expiresAt = await _storage.read(key: AppConstants.keyAccessExpiresAt);
    final sessionId = await _storage.read(key: AppConstants.keySessionId);
    return StoredTokens(
      accessToken: access,
      refreshToken: refresh,
      accessTokenExpiresAt: expiresAt,
      sessionId: sessionId,
    );
  }

  @override
  Future<void> saveTokens(StoredTokens tokens) async {
    await _storage.write(
      key: AppConstants.keyAccessToken,
      value: tokens.accessToken,
    );
    await _storage.write(
      key: AppConstants.keyRefreshToken,
      value: tokens.refreshToken,
    );
    if (tokens.accessTokenExpiresAt != null) {
      await _storage.write(
        key: AppConstants.keyAccessExpiresAt,
        value: tokens.accessTokenExpiresAt,
      );
    }
    if (tokens.sessionId != null) {
      await _storage.write(
        key: AppConstants.keySessionId,
        value: tokens.sessionId,
      );
    }
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: AppConstants.keyAccessToken);
    await _storage.delete(key: AppConstants.keyRefreshToken);
    await _storage.delete(key: AppConstants.keyAccessExpiresAt);
    await _storage.delete(key: AppConstants.keySessionId);
  }
}

final Provider<TokenStore> tokenStoreProvider = Provider<TokenStore>(
  (ref) => SecureTokenStore(),
);
