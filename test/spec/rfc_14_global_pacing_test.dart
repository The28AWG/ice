import 'package:ice/ice.dart';
import 'package:test/test.dart';

// RFC 8445 §14.2 — Global pacing (1 tx / 5ms)

void main() {
  test('GlobalPacingLimiter enforces 5ms minimum interval', () {
    final limiter = GlobalPacingLimiter();
    final t0 = DateTime(2020, 1, 1, 12, 0, 0);

    expect(limiter.delayUntilAllowed(t0), Duration.zero);

    limiter.recordTransmit(t0);
    expect(
      limiter.delayUntilAllowed(t0.add(const Duration(milliseconds: 2))),
      const Duration(milliseconds: 3),
    );
    expect(
      limiter.delayUntilAllowed(t0.add(const Duration(milliseconds: 5))),
      Duration.zero,
    );
  });
}
