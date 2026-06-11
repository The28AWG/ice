import 'package:ice/ice.dart';
import 'package:test/test.dart';

// RFC 8445 §4 — Terminology

void main() {
  group('TransportAddress', () {
    test('equality by host, port, protocol', () {
      const a = TransportAddress(host: '10.0.0.1', port: 5000);
      const b = TransportAddress(host: '10.0.0.1', port: 5000);
      const c = TransportAddress(host: '10.0.0.2', port: 5000);

      expect(a, equals(b));
      expect(a, isNot(equals(c)));
    });
  });

  group('Foundation', () {
    test('rejects empty and too long values', () {
      expect(
        () => Foundation.create(''),
        throwsA(isA<InvalidIceParametersException>()),
      );
      expect(
        () => Foundation.create('x' * 33),
        throwsA(isA<InvalidIceParametersException>()),
      );
    });

    test('accepts up to 32 characters', () {
      final foundation = Foundation.create('a' * 32);
      expect(foundation.value.length, 32);
    });
  });

  group('Candidate', () {
    test('holds type, priority, foundation, base, componentId', () {
      const address = TransportAddress(host: '192.0.2.1', port: 3478);
      final candidate = Candidate(
        address: address,
        type: CandidateType.host,
        priority: 2130706431,
        foundation: Foundation('f1'),
        base: address,
        componentId: 1,
      );

      expect(candidate.type, CandidateType.host);
      expect(candidate.priority, 2130706431);
      expect(candidate.foundation.value, 'f1');
      expect(candidate.base, address);
      expect(candidate.componentId, 1);
    });
  });

  group('CandidatePair', () {
    test('combines local and remote with default frozen state', () {
      const addr = TransportAddress(host: '10.0.0.1', port: 9);
      final local = Candidate(
        address: addr,
        type: CandidateType.host,
        priority: 100,
        foundation: Foundation('1'),
        base: addr,
        componentId: 1,
      );
      final remote = Candidate(
        address: const TransportAddress(host: '10.0.0.2', port: 9),
        type: CandidateType.host,
        priority: 90,
        foundation: Foundation('2'),
        base: const TransportAddress(host: '10.0.0.2', port: 9),
        componentId: 1,
      );

      final pair = CandidatePair(local: local, remote: remote);

      expect(pair.local, local);
      expect(pair.remote, remote);
      expect(pair.state, PairState.frozen);
      expect(pair.nominated, isFalse);
      expect(pair.isDefault, isFalse);
    });
  });
}
