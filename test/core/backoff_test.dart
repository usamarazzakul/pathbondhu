import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pathbondhu/core/network/backoff.dart';

void main() {
  test('grows exponentially and caps at maxMs', () {
    final zero = Backoff.compute(0, baseMs: 500, maxMs: 4000, jitterFraction: 0);
    final one = Backoff.compute(1, baseMs: 500, maxMs: 4000, jitterFraction: 0);
    final two = Backoff.compute(2, baseMs: 500, maxMs: 4000, jitterFraction: 0);
    final capped = Backoff.compute(10, baseMs: 500, maxMs: 4000, jitterFraction: 0);

    expect(zero.inMilliseconds, 500);
    expect(one.inMilliseconds, 1000);
    expect(two.inMilliseconds, 2000);
    expect(capped.inMilliseconds, 4000);
  });

  test('stays bounded when jitter is enabled', () {
    final rng = Random(42);
    for (var i = 0; i < 20; i++) {
      final d = Backoff.compute(i, baseMs: 500, maxMs: 5000, random: rng);
      expect(d.inMilliseconds, inInclusiveRange(500, 5000));
    }
  });
}
