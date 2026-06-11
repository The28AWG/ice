import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §8.2 — Lite Concluding ICE

void main() {
  group('canLitePairCandidates', () {
    test('requires same component, transport and IP family', () {
      final local = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'l',
      );
      final remote = testCandidate(
        host: '192.0.2.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'r',
      );
      expect(canLitePairCandidates(local, remote), isTrue);

      final wrongComponent = remote.copyWith(componentId: 2);
      expect(canLitePairCandidates(local, wrongComponent), isFalse);

      final tcpAddr = TransportAddress(
        host: '192.0.2.1',
        port: 5000,
        protocol: TransportProtocol.tcp,
      );
      final tcpRemote = Candidate(
        address: tcpAddr,
        type: CandidateType.host,
        priority: 300,
        foundation: Foundation('r'),
        base: tcpAddr,
        componentId: 1,
      );
      expect(canLitePairCandidates(local, tcpRemote), isFalse);
    });
  });

  group('concludeLiteToLite', () {
    test('single pair per component completes ICE', () {
      final local = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'l',
      );
      final remote = testCandidate(
        host: '192.0.2.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'r',
      );

      final outcome = concludeLiteToLite(
        streamId: 's1',
        local: [local],
        remote: [remote],
        localRole: IceRole.controlling,
      );

      expect(outcome.needsCandidateReexchange, isFalse);
      expect(outcome.sessionState, IceSessionState.completed);
      expect(outcome.validListSet.validListFor('s1').pairs, hasLength(1));
    });

    test('RFC 6724 prefers global IPv6 remote over Teredo', () {
      final local = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 100,
        foundation: 'l',
      );
      final remoteGlobal = testCandidate(
        host: '2400:3200::1',
        port: 5000,
        componentId: 1,
        priority: 50,
        foundation: 'r-global',
      );
      final remoteTeredo = testCandidate(
        host: '2001:4860:4860::8888',
        port: 5000,
        componentId: 1,
        priority: 500,
        foundation: 'r-teredo',
      );

      final pick = pickLiteToLitePair([
        CandidatePair(local: local, remote: remoteTeredo),
        CandidatePair(local: local, remote: remoteGlobal),
      ], IceRole.controlling);

      expect(pick?.remote.address.host, '2400:3200::1');
    });

    test('multiple pairs per component requires re-exchange', () {
      final local = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'l1',
      );
      final local2 = testCandidate(
        host: '10.0.0.2',
        port: 5000,
        componentId: 1,
        priority: 100,
        foundation: 'l2',
      );
      final remote = testCandidate(
        host: '192.0.2.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'r',
      );

      final outcome = concludeLiteToLite(
        streamId: 's1',
        local: [local, local2],
        remote: [remote],
        localRole: IceRole.controlling,
      );

      expect(outcome.needsCandidateReexchange, isTrue);
      expect(outcome.sessionState, IceSessionState.running);
      expect(
        outcome.validListSet.validListFor('s1').pairs.first.local.address.host,
        '10.0.0.1',
      );
    });
  });

  group('onLiteFullNominationAccepted', () {
    test('marks nominated and completes when all components done', () {
      final pair = CandidatePair(
        local: testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'l',
        ),
        remote: testCandidate(
          host: '192.0.2.1',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'r',
        ),
      );
      final validListSet = ValidListSet(
        lists: {
          's1': ValidList(pairs: [pair]),
        },
      );
      final checklistSet = ChecklistSet(
        checklists: [
          Checklist(
            streamId: 's1',
            pairs: const [],
            state: ChecklistState.running,
          ),
        ],
      );

      final outcome = onLiteFullNominationAccepted(
        streamId: 's1',
        validListSet: validListSet,
        checklistSet: checklistSet,
        nominatedPair: pair,
      );

      expect(
        outcome.validListSet.validListFor('s1').pairs.first.nominated,
        isTrue,
      );
      expect(outcome.sessionState, IceSessionState.completed);
      expect(outcome.needsCandidateReexchange, isFalse);
    });
  });

  group('compareRfc6724Addresses', () {
    test('higher precedence wins; equal precedence uses smaller label', () {
      expect(
        compareRfc6724Addresses('2400:3200::1', '2001:4860::1'),
        lessThan(0),
      );
      expect(compareRfc6724Addresses('10.0.0.1', '10.0.0.2'), 0);
    });
  });

  group('isLiteFullSessionComplete', () {
    test('true when all components nominated', () {
      final pair = CandidatePair(
        local: testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'l',
        ),
        remote: testCandidate(
          host: '192.0.2.1',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'r',
        ),
        nominated: true,
      );

      expect(
        isLiteFullSessionComplete(
          validList: ValidList(pairs: [pair]),
          componentIds: {1},
        ),
        isTrue,
      );
    });
  });
}
