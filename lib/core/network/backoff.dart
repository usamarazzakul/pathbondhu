import 'dart:math';

import '../constants.dart';

/// Computes bounded exponential backoff with optional jitter for retries.
abstract final class Backoff {
  static final Random _defaultRandom = Random();

  static Duration compute(
    int attempt, {
    int baseMs = AppConstants.baseBackoffMs,
    int maxMs = AppConstants.maxBackoffMs,
    Random? random,
    double jitterFraction = 0.2,
  }) {
    final safeAttempt = attempt < 0 ? 0 : attempt;
    final expMs = min(maxMs, baseMs * (1 << min(safeAttempt, 16)));
    final rng = random ?? _defaultRandom;
    final jitterSpan = (expMs * jitterFraction).round();
    final jitter = jitterSpan > 0 ? rng.nextInt(jitterSpan + 1) : 0;
    return Duration(milliseconds: min(maxMs, expMs + jitter));
  }
}
