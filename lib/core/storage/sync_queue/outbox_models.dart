/// Durable sync state for a single queued local mutation.
enum SyncItemStatus {
  pending,
  syncing,
  failed;

  static SyncItemStatus parse(String raw) => switch (raw) {
    'syncing' => SyncItemStatus.syncing,
    'failed' => SyncItemStatus.failed,
    _ => SyncItemStatus.pending,
  };
}

/// Immutable outbox queue row uploaded via `POST /sync/push`.
final class OutboxMutation {
  const OutboxMutation({
    required this.mutationId,
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.payloadJson,
    required this.status,
    required this.retryCount,
    required this.nextRetryAtMs,
    required this.createdAtMs,
    this.lastError,
  });

  final String mutationId;
  final String entityType;
  final String entityId;
  final String operation;
  final String payloadJson;
  final SyncItemStatus status;
  final int retryCount;
  final int nextRetryAtMs;
  final int createdAtMs;
  final String? lastError;

  Map<String, Object?> toRow() => <String, Object?>{
    'mutation_id': mutationId,
    'entity_type': entityType,
    'entity_id': entityId,
    'operation': operation,
    'payload_json': payloadJson,
    'status': status.name,
    'retry_count': retryCount,
    'next_retry_at_ms': nextRetryAtMs,
    'last_error': lastError,
    'created_at_ms': createdAtMs,
  };

  factory OutboxMutation.fromRow(Map<String, Object?> row) => OutboxMutation(
    mutationId: row['mutation_id']! as String,
    entityType: row['entity_type']! as String,
    entityId: row['entity_id']! as String,
    operation: row['operation']! as String,
    payloadJson: row['payload_json']! as String,
    status: SyncItemStatus.parse(row['status']! as String),
    retryCount: row['retry_count']! as int,
    nextRetryAtMs: row['next_retry_at_ms']! as int,
    createdAtMs: row['created_at_ms']! as int,
    lastError: row['last_error'] as String?,
  );
}
