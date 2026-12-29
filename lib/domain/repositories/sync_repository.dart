import '../../core/errors/result.dart';
import '../entities/progress.dart';

/// Orchestrates outbox `POST /sync/push` + cursor `GET /sync/pull` cycles.
abstract interface class SyncRepository {
  Future<Result<SyncRunResult>> syncNow();
  Future<SyncDiagnostics> getDiagnostics({
    required bool isOnline,
    required bool wsConnected,
  });
  Future<void> clearLocalCache();
}
