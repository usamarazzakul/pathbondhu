/// Central configuration constants for PathBondhu.
/// Override URLs at build time via `--dart-define=API_BASE_URL=...`.
abstract final class AppConstants {
  static const String appName = 'PathBondhu';
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://jobs-task-api.bornocode.com/api/v1',
  );
  static const String wsUrl = String.fromEnvironment(
    'WS_URL',
    defaultValue: 'wss://jobs-task-api.bornocode.com/ws',
  );

  // Network & retry policy (in milliseconds so non-theme code stays clean).
  static const int connectTimeoutMs = 10000;
  static const int receiveTimeoutMs = 15000;
  static const int sendTimeoutMs = 15000;
  static const int maxIdempotentRetries = 3;
  static const int baseBackoffMs = 500;
  static const int maxBackoffMs = 30000;

  // WebSocket lifecycle.
  static const int wsHeartbeatMs = 25000;
  static const int wsAuthTimeoutMs = 10000;
  static const int wsCloseAuthFailed = 4401;
  static const int wsCloseSessionRevoked = 4403;
  static const int wsCloseServerRestart = 1001;

  // Local SQLite database.
  static const String dbFileName = 'pathbondhu.db';
  static const int dbVersion = 1;

  // Secure storage keys (tokens never stored in plain SQLite or logs).
  static const String keyAccessToken = 'pb_access_token';
  static const String keyRefreshToken = 'pb_refresh_token';
  static const String keyAccessExpiresAt = 'pb_access_expires_at';
  static const String keySessionId = 'pb_session_id';
}
