# PathBondhu — Technical Notes

This file accompanies the repository and summarizes key engineering trade-offs.

- **State Management:** Riverpod 3.x (`Notifier`, `AsyncNotifier`, `Provider`) — no legacy providers.
- **Reliability Strategy:** Local cache + persisted outbox sync queue with client idempotency keys and exponential backoff.
- **Time Seam:** `package:clock` via `clockProvider` for deterministic tests.
- **Error Handling:** Sealed `Result<T>` / `Failure` mapping to human-readable messages and actionable retry states.
- **Full Approach & Trade-Offs:** See the public Google Doc linked in the submission.
