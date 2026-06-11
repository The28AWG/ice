import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/rfc8445_examples.dart';

// RFC 8445 §6.1.2.3 — Computing Pair Priority

/// §15.1 host priority: 126×2²⁴ + 65535×2⁸ + 255.
const _exampleHostPriority = 2130706431;

/// §15.1 srflx priority: 100×2²⁴ + 65535×2⁸ + 255.
const _exampleSrflxPriority = 1694498815;

Candidate _candidate(int priority) {
  const address = TransportAddress(host: '10.0.0.1', port: 9);
  return Candidate(
    address: address,
    type: CandidateType.host,
    priority: priority,
    foundation: Foundation('f'),
    base: address,
    componentId: 1,
  );
}

void main() {
  group('computePairPriority', () {
    test('formula with G > D', () {
      const g = 2130706431;
      const d = 1000;
      final min = d;
      final max = g;
      final expected = (min << 32) + (max << 1) + 1;

      expect(
        computePairPriority(controllingPriority: g, controlledPriority: d),
        expected,
      );
    });

    test('formula with G < D', () {
      const g = 1000;
      const d = 2130706431;
      final min = g;
      final max = d;
      final expected = (min << 32) + (max << 1);

      expect(
        computePairPriority(controllingPriority: g, controlledPriority: d),
        expected,
      );
    });

    test('formula with G == D', () {
      const g = 2130706431;
      const expected = (g << 32) + (g << 1);

      expect(
        computePairPriority(controllingPriority: g, controlledPriority: g),
        expected,
      );
    });
  });

  group('RFC §15.1 example priorities', () {
    late Candidate hostL;
    late Candidate srflxL;
    late Candidate hostR;

    setUp(() {
      hostL = Example15_1Ipv4.localCandidatesL().firstWhere(
        (c) => c.type == CandidateType.host,
      );
      srflxL = Example15_1Ipv4.localCandidatesL().firstWhere(
        (c) => c.type == CandidateType.serverReflexive,
      );
      hostR = Example15_1Ipv4.localCandidatesR().single;
    });

    test('host candidate priority matches §5.1.2.1 formula', () {
      expect(hostL.priority, _exampleHostPriority);
      expect(hostL.priority >> 24, 126);
    });

    test('srflx candidate uses configurable typePref 100', () {
      expect(srflxL.priority, _exampleSrflxPriority);
      expect(srflxL.priority >> 24, 100);
    });

    test('pair L1 priority when L is controlling (§15.1)', () {
      final priority = computePairPriorityForRole(
        local: hostL,
        remote: hostR,
        localRole: IceRole.controlling,
      );

      expect(
        priority,
        (_exampleHostPriority << 32) + (_exampleHostPriority << 1),
      );
    });

    test('R1 pair priority exceeds R2 when R is controlled', () {
      final r1 = computePairPriorityForRole(
        local: hostR,
        remote: hostL,
        localRole: IceRole.controlled,
      );
      final r2 = computePairPriorityForRole(
        local: hostR,
        remote: srflxL,
        localRole: IceRole.controlled,
      );

      expect(r1, greaterThan(r2));
    });

    test('buildChecklistSet orders R pairs R1 before R2 (§15.1)', () {
      final set = buildChecklistSet(
        streams: [
          ChecklistStreamInput(
            streamId: 's1',
            local: Example15_1Ipv4.localCandidatesR(),
            remote: Example15_1Ipv4.remoteCandidatesFromL(),
          ),
        ],
        localRole: IceRole.controlled,
      );

      expect(
        set.checklists.first.pairs.first.remote.address.host,
        Example15_1Ipv4.agentLHost,
      );
    });
  });

  group('orderPairsByPriority', () {
    test('every adjacent pair is descending by computed priority', () {
      final pairs = [
        CandidatePair(local: _candidate(100), remote: _candidate(50)),
        CandidatePair(local: _candidate(2130706431), remote: _candidate(1000)),
        CandidatePair(local: _candidate(500), remote: _candidate(400)),
      ];

      final ordered = orderPairsByPriority(
        pairs: pairs,
        localRole: IceRole.controlling,
      );

      for (var i = 0; i < ordered.length - 1; i++) {
        final current = computePairPriorityForRole(
          local: ordered[i].local,
          remote: ordered[i].remote,
          localRole: IceRole.controlling,
        );
        final next = computePairPriorityForRole(
          local: ordered[i + 1].local,
          remote: ordered[i + 1].remote,
          localRole: IceRole.controlling,
        );
        expect(current, greaterThanOrEqualTo(next));
      }
    });

    test('sorts descending by pair priority', () {
      final high = CandidatePair(
        local: _candidate(2130706431),
        remote: _candidate(1000),
      );
      final low = CandidatePair(local: _candidate(100), remote: _candidate(50));

      final ordered = orderPairsByPriority(
        pairs: [low, high],
        localRole: IceRole.controlling,
      );

      expect(ordered.first, high);
      expect(ordered.last, low);
    });

    test('stable order for equal priorities', () {
      final first = CandidatePair(
        local: _candidate(1000),
        remote: _candidate(500),
      );
      final second = CandidatePair(
        local: _candidate(1000),
        remote: _candidate(500),
      );

      final ordered = orderPairsByPriority(
        pairs: [first, second],
        localRole: IceRole.controlling,
      );

      expect(ordered.first, first);
      expect(ordered[1], second);
    });

    test('swaps G/D when local is controlled', () {
      final local = _candidate(100);
      final remote = _candidate(200);
      final asControlling = computePairPriorityForRole(
        local: local,
        remote: remote,
        localRole: IceRole.controlling,
      );
      final asControlled = computePairPriorityForRole(
        local: local,
        remote: remote,
        localRole: IceRole.controlled,
      );

      expect(asControlling, isNot(asControlled));
    });
  });
}
