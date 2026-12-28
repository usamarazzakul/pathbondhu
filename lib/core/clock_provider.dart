import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Deterministic time seam. Always read `ref.read(clockProvider).now()`
/// instead of calling `DateTime.now()` directly.
final Provider<Clock> clockProvider = Provider<Clock>(
  (ref) => const Clock(),
);
