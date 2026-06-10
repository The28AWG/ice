import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §5.4 — ICE Mismatch

void main() {
  group('IceMismatchInfo', () {
    test('detected flag with optional reason', () {
      const info = IceMismatchInfo(detected: true, reason: 'ALG rewrite');
      expect(info.detected, isTrue);
      expect(info.reason, 'ALG rewrite');
    });

    test('iceMismatchAbsent is not detected', () {
      expect(iceMismatchAbsent.detected, isFalse);
    });
  });

  group('dispatchIceMismatch', () {
    test('invokes handler with detected true', () {
      IceMismatchInfo? received;
      dispatchIceMismatch(
        (info) => received = info,
        reason: 'address rewrite',
      );

      expect(received?.detected, isTrue);
      expect(received?.reason, 'address rewrite');
    });
  });

  group('IceParameters.iceMismatch', () {
    test('peerReportsIceMismatch when flag set', () {
      final params = IceParameters(
        candidates: [
          testCandidate(
            host: '10.0.0.1',
            port: 5000,
            componentId: 1,
            priority: 300,
            foundation: 'f',
          ),
        ],
        implementation: IceImplementation.full,
        credentials: IceCredentials.generate(),
        iceMismatch: true,
      );

      expect(params.peerReportsIceMismatch, isTrue);
      expect(params.mismatchInfo.detected, isTrue);
    });

    test('withIceMismatchReported sets flag for peer notify', () {
      final base = IceParameters(
        candidates: [
          testCandidate(
            host: '10.0.0.1',
            port: 5000,
            componentId: 1,
            priority: 300,
            foundation: 'f',
          ),
        ],
        implementation: IceImplementation.full,
        credentials: IceCredentials.generate(),
      );

      final reported = base.withIceMismatchReported();
      expect(reported.iceMismatch, isTrue);
      expect(base.iceMismatch, isNull);
    });

    test('validate accepts mismatch flag', () {
      final params = IceParameters(
        candidates: [
          testCandidate(
            host: '10.0.0.1',
            port: 5000,
            componentId: 1,
            priority: 300,
            foundation: 'f',
          ),
        ],
        implementation: IceImplementation.full,
        credentials: IceCredentials.generate(),
        iceMismatch: true,
      );

      expect(params.validate, returnsNormally);
    });
  });
}
