import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §6.1.2.2 — Forming Candidate Pairs

void main() {
  group('formCandidatePairs', () {
    test('pairs same component and IP family', () {
      final local = [
        testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 1,
          priority: 100,
          foundation: 'l1',
        ),
      ];
      final remote = [
        testCandidate(
          host: '192.0.2.1',
          port: 5000,
          componentId: 1,
          priority: 90,
          foundation: 'r1',
        ),
      ];

      final pairs = formCandidatePairs(local: local, remote: remote);

      expect(pairs.length, 1);
      expect(pairs.first.local.componentId, 1);
    });

    test('skips different component ids', () {
      final local = [
        testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 1,
          priority: 100,
          foundation: 'l1',
        ),
      ];
      final remote = [
        testCandidate(
          host: '192.0.2.1',
          port: 5000,
          componentId: 2,
          priority: 90,
          foundation: 'r1',
        ),
      ];

      expect(formCandidatePairs(local: local, remote: remote), isEmpty);
    });

    test('does not mutate input candidate lists', () {
      final local = [
        testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 1,
          priority: 100,
          foundation: 'l1',
        ),
      ];
      final remote = [
        testCandidate(
          host: '192.0.2.1',
          port: 5000,
          componentId: 1,
          priority: 90,
          foundation: 'r1',
        ),
      ];
      final localCopy = List<Candidate>.of(local);
      final remoteCopy = List<Candidate>.of(remote);

      formCandidatePairs(local: local, remote: remote);

      expect(local, localCopy);
      expect(remote, remoteCopy);
    });

    test('IPv6 link-local does not pair with global', () {
      final local = [
        testCandidate(
          host: 'fe80::1',
          port: 5000,
          componentId: 1,
          priority: 100,
          foundation: 'l1',
        ),
      ];
      final remote = [
        testCandidate(
          host: '2001:db8::1',
          port: 5000,
          componentId: 1,
          priority: 90,
          foundation: 'r1',
        ),
      ];

      expect(formCandidatePairs(local: local, remote: remote), isEmpty);
    });
  });

  group('buildChecklist', () {
    test('prunes lower priority redundant pair after sort', () {
      final base = const TransportAddress(host: '10.0.0.1', port: 4999);
      final remote = testCandidate(
        host: '192.0.2.1',
        port: 5000,
        componentId: 1,
        priority: 90,
        foundation: 'r',
      );
      final srflx = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 100,
        foundation: 's',
        type: CandidateType.serverReflexive,
        base: base,
      );
      final host = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'h',
        base: base,
      );

      final checklist = buildChecklist(
        ChecklistBuildInput(
          streamId: 's1',
          local: [srflx, host],
          remote: [remote],
          localRole: IceRole.controlling,
        ),
      );

      expect(checklist.pairs.length, 1);
      expect(checklist.pairs.first.local.foundation.value, 'h');
    });
  });

  group('pruneRedundantPairs', () {
    test('removes pair with same local base and remote address', () {
      final base = const TransportAddress(host: '10.0.0.1', port: 4999);
      final high = CandidatePair(
        local: testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 1,
          priority: 200,
          foundation: 'h',
          base: base,
        ),
        remote: testCandidate(
          host: '192.0.2.1',
          port: 5000,
          componentId: 1,
          priority: 90,
          foundation: 'r',
        ),
      );
      final low = CandidatePair(
        local: testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 1,
          priority: 100,
          foundation: 's',
          type: CandidateType.serverReflexive,
          base: base,
        ),
        remote: testCandidate(
          host: '192.0.2.1',
          port: 5000,
          componentId: 1,
          priority: 80,
          foundation: 'r',
        ),
      );

      final pruned = pruneRedundantPairs([high, low]);

      expect(pruned, [high]);
    });
  });

  group('enforcePairLimit', () {
    test('limits total pairs across checklist set', () {
      final stream1 = ChecklistStreamInput(
        streamId: 'audio',
        local: [
          testCandidate(
            host: '10.0.0.1',
            port: 5000,
            componentId: 1,
            priority: 300,
            foundation: 'l1',
          ),
          testCandidate(
            host: '10.0.0.2',
            port: 5000,
            componentId: 1,
            priority: 200,
            foundation: 'l2',
          ),
        ],
        remote: [
          testCandidate(
            host: '192.0.2.1',
            port: 5000,
            componentId: 1,
            priority: 300,
            foundation: 'r1',
          ),
          testCandidate(
            host: '192.0.2.2',
            port: 5000,
            componentId: 1,
            priority: 200,
            foundation: 'r2',
          ),
        ],
      );

      final set = buildChecklistSet(
        streams: [stream1],
        localRole: IceRole.controlling,
        config: const ChecklistConfig(maxPairs: 2),
      );

      expect(set.totalPairs, 2);
    });

    test('removes lowest priority pairs across multiple streams', () {
      final highRemote = testCandidate(
        host: '192.0.2.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'r1',
      );
      final lowRemote = testCandidate(
        host: '192.0.2.2',
        port: 5000,
        componentId: 1,
        priority: 50,
        foundation: 'r2',
      );
      final audio = ChecklistStreamInput(
        streamId: 'audio',
        local: [
          testCandidate(
            host: '10.0.0.1',
            port: 5000,
            componentId: 1,
            priority: 300,
            foundation: 'a1',
          ),
          testCandidate(
            host: '10.0.0.2',
            port: 5000,
            componentId: 1,
            priority: 250,
            foundation: 'a2',
          ),
        ],
        remote: [highRemote, lowRemote],
      );
      final video = ChecklistStreamInput(
        streamId: 'video',
        local: [
          testCandidate(
            host: '10.0.0.3',
            port: 5000,
            componentId: 1,
            priority: 40,
            foundation: 'v1',
          ),
        ],
        remote: [
          testCandidate(
            host: '192.0.2.3',
            port: 5000,
            componentId: 1,
            priority: 40,
            foundation: 'v2',
          ),
        ],
      );

      final set = buildChecklistSet(
        streams: [audio, video],
        localRole: IceRole.controlling,
        config: const ChecklistConfig(maxPairs: 2),
      );

      expect(set.totalPairs, 2);
      expect(
        set.checklists.firstWhere((c) => c.streamId == 'video').pairs,
        isEmpty,
      );
      expect(
        set.checklists.firstWhere((c) => c.streamId == 'audio').pairs.length,
        2,
      );
    });
  });

  group('buildChecklistSet', () {
    test('creates one checklist per data stream', () {
      final set = buildChecklistSet(
        streams: [
          ChecklistStreamInput(
            streamId: 'audio',
            local: [
              testCandidate(
                host: '10.0.0.1',
                port: 5000,
                componentId: 1,
                priority: 100,
                foundation: 'a',
              ),
            ],
            remote: [
              testCandidate(
                host: '192.0.2.1',
                port: 5000,
                componentId: 1,
                priority: 90,
                foundation: 'r',
              ),
            ],
          ),
          ChecklistStreamInput(
            streamId: 'video',
            local: [
              testCandidate(
                host: '10.0.0.2',
                port: 5000,
                componentId: 1,
                priority: 100,
                foundation: 'v',
              ),
            ],
            remote: [
              testCandidate(
                host: '192.0.2.2',
                port: 5000,
                componentId: 1,
                priority: 90,
                foundation: 'r2',
              ),
            ],
          ),
        ],
        localRole: IceRole.controlling,
      );

      expect(set.checklists.length, 2);
      expect(set.checklists.map((c) => c.streamId), ['audio', 'video']);
    });
  });

  group('markDefaultPairs', () {
    test('marks default candidate pair', () {
      final localDefault = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 100,
        foundation: 'l',
      );
      final remoteDefault = testCandidate(
        host: '192.0.2.1',
        port: 5000,
        componentId: 1,
        priority: 90,
        foundation: 'r',
      );
      final pair = CandidatePair(local: localDefault, remote: remoteDefault);

      final marked = markDefaultPairs(
        pairs: [pair],
        localDefaults: {1: localDefault},
        remoteDefaults: {1: remoteDefault},
      );

      expect(marked.first.isDefault, isTrue);
    });
  });
}
