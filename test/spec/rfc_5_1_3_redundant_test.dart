import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §5.1.3 — Eliminating Redundant Candidates

void main() {
  group('eliminateRedundantCandidates', () {
    test('removes lower priority when address and base match', () {
      const base = TransportAddress(host: '10.0.0.1', port: 5000);
      final host = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 200,
        foundation: 'h1',
        base: base,
      );
      final srflx = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 100,
        foundation: 's1',
        type: CandidateType.serverReflexive,
        base: base,
      );

      final result = eliminateRedundantCandidates([host, srflx]);

      expect(result, [host]);
    });

    test('three redundant candidates leave highest priority only', () {
      const base = TransportAddress(host: '10.0.0.1', port: 5000);
      final host = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'h',
        base: base,
      );
      final srflx = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 200,
        foundation: 's',
        type: CandidateType.serverReflexive,
        base: base,
      );
      final relay = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 100,
        foundation: 't',
        type: CandidateType.relayed,
        base: base,
      );

      final result = eliminateRedundantCandidates([srflx, relay, host]);

      expect(result, [host]);
    });

    test('output is stable regardless of input order', () {
      const base = TransportAddress(host: '10.0.0.1', port: 5000);
      final host = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'h',
        base: base,
      );
      final srflx = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 200,
        foundation: 's',
        type: CandidateType.serverReflexive,
        base: base,
      );

      final forward = eliminateRedundantCandidates([host, srflx]);
      final reverse = eliminateRedundantCandidates([srflx, host]);

      expect(forward, reverse);
      expect(forward, [host]);
    });

    test('does not mutate input list', () {
      const base = TransportAddress(host: '10.0.0.1', port: 5000);
      final input = [
        testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 1,
          priority: 200,
          foundation: 'h',
          base: base,
        ),
        testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 1,
          priority: 100,
          foundation: 's',
          type: CandidateType.serverReflexive,
          base: base,
        ),
      ];
      final snapshot = List<Candidate>.of(input);

      eliminateRedundantCandidates(input);

      expect(input, snapshot);
    });

    test('keeps both when transport protocol differs', () {
      const udp = TransportAddress(host: '10.0.0.1', port: 5000);
      final udpCandidate = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 200,
        foundation: 'u',
        base: udp,
      );
      final tcpAddr = TransportAddress(
        host: '10.0.0.1',
        port: 5000,
        protocol: TransportProtocol.tcp,
      );
      final tcpCandidate = Candidate(
        address: tcpAddr,
        type: CandidateType.host,
        priority: 100,
        foundation: Foundation('t'),
        base: tcpAddr,
        componentId: 1,
      );

      final result = eliminateRedundantCandidates([udpCandidate, tcpCandidate]);

      expect(result.length, 2);
    });

    test('keeps both when base differs', () {
      final a = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 200,
        foundation: 'a',
      );
      final b = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 100,
        foundation: 'b',
        base: const TransportAddress(host: '10.0.0.2', port: 5000),
      );

      final result = eliminateRedundantCandidates([a, b]);

      expect(result.length, 2);
    });
  });
}
