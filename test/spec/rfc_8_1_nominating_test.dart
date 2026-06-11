import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §8.1 — Nominating Pairs and Concluding ICE

void main() {
  group('selectPairForNomination', () {
    test('controlling picks highest priority valid pair', () {
      final low = CandidatePair(
        local: testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 1,
          priority: 100,
          foundation: 'l1',
        ),
        remote: testCandidate(
          host: '192.0.2.1',
          port: 5000,
          componentId: 1,
          priority: 100,
          foundation: 'r1',
        ),
      );
      final high = CandidatePair(
        local: testCandidate(
          host: '10.0.0.2',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'l2',
        ),
        remote: testCandidate(
          host: '192.0.2.2',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'r2',
        ),
      );
      final validList = ValidList(pairs: [low, high]);

      final picked = selectPairForNomination(
        validList: validList,
        componentId: 1,
        localRole: IceRole.controlling,
      );

      expect(picked?.local.address.host, '10.0.0.2');
    });

    test('returns null for controlled agent', () {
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

      expect(
        selectPairForNomination(
          validList: ValidList(pairs: [pair]),
          componentId: 1,
          localRole: IceRole.controlled,
        ),
        isNull,
      );
    });

    test('does not nominate same component twice', () {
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
        selectPairForNomination(
          validList: ValidList(pairs: [pair]),
          componentId: 1,
          localRole: IceRole.controlling,
        ),
        isNull,
      );
    });
  });

  group('nextComponentForNomination', () {
    test('returns first component without nomination', () {
      final pair = CandidatePair(
        local: testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 2,
          priority: 300,
          foundation: 'l',
        ),
        remote: testCandidate(
          host: '192.0.2.1',
          port: 5000,
          componentId: 2,
          priority: 300,
          foundation: 'r',
        ),
      );

      expect(nextComponentForNomination(ValidList(pairs: [pair])), 2);
    });

    test('returns null when every component nominated', () {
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

      expect(nextComponentForNomination(ValidList(pairs: [pair])), isNull);
    });
  });

  group('prepareNomination', () {
    test('enqueues pair with nominate flag', () {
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
      final queue = TriggeredCheckQueue();

      final plan = prepareNomination(
        streamId: 's1',
        validList: ValidList(pairs: [pair]),
        localRole: IceRole.controlling,
        triggeredQueue: queue,
      );

      expect(plan, isNotNull);
      expect(queue.length, 1);
      expect(plan!.pair.state, PairState.waiting);
      expect(queue.popEntry()?.nominate, isTrue);
    });

    test('returns null when all components already nominated', () {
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
        prepareNomination(
          streamId: 's1',
          validList: ValidList(pairs: [pair]),
          localRole: IceRole.controlling,
          triggeredQueue: TriggeredCheckQueue(),
        ),
        isNull,
      );
    });

    test('nominates next unnominated component (§8.1.1 R3)', () {
      final rtp = CandidatePair(
        local: testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'l1',
        ),
        remote: testCandidate(
          host: '192.0.2.1',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'r1',
        ),
        nominated: true,
      );
      final rtcp = CandidatePair(
        local: testCandidate(
          host: '10.0.0.1',
          port: 5001,
          componentId: 2,
          priority: 200,
          foundation: 'l2',
        ),
        remote: testCandidate(
          host: '192.0.2.1',
          port: 5001,
          componentId: 2,
          priority: 200,
          foundation: 'r2',
        ),
      );
      final queue = TriggeredCheckQueue();

      final plan = prepareNomination(
        streamId: 's1',
        validList: ValidList(pairs: [rtp, rtcp]),
        localRole: IceRole.controlling,
        triggeredQueue: queue,
      );

      expect(plan?.pair.local.componentId, 2);
      expect(queue.popEntry()?.nominate, isTrue);
    });
  });

  group('onPairNominated', () {
    test('removes pairs for nominated component from checklist', () {
      final c1 = CandidatePair(
        local: testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'l1',
        ),
        remote: testCandidate(
          host: '192.0.2.1',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'r1',
        ),
        state: PairState.inProgress,
      );
      final c2 = CandidatePair(
        local: testCandidate(
          host: '10.0.0.1',
          port: 5001,
          componentId: 2,
          priority: 200,
          foundation: 'l2',
        ),
        remote: testCandidate(
          host: '192.0.2.1',
          port: 5001,
          componentId: 2,
          priority: 200,
          foundation: 'r2',
        ),
      );
      final set = ChecklistSet(
        checklists: [
          Checklist(streamId: 's1', pairs: [c1, c2]),
        ],
      );
      final queues = createTriggeredQueues(['s1']);
      queues['s1']!.enqueue(c1);

      final outcome = onPairNominated(
        checklistSet: set,
        triggeredQueues: queues,
        streamId: 's1',
        componentId: 1,
      );

      expect(outcome.checklistSet.checklists.first.pairs, hasLength(1));
      expect(
        outcome.checklistSet.checklists.first.pairs.first.local.componentId,
        2,
      );
      expect(queues['s1']!.isEmpty, isTrue);
      expect(outcome.cancelledInProgress, hasLength(1));
    });
  });

  group('concludeChecklistIfNominated', () {
    test('stays Running until all components nominated (§8.1.2 R10)', () {
      final rtp = CandidatePair(
        local: testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'l1',
        ),
        remote: testCandidate(
          host: '192.0.2.1',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'r1',
        ),
        nominated: true,
      );
      final rtcp = CandidatePair(
        local: testCandidate(
          host: '10.0.0.1',
          port: 5001,
          componentId: 2,
          priority: 200,
          foundation: 'l2',
        ),
        remote: testCandidate(
          host: '192.0.2.1',
          port: 5001,
          componentId: 2,
          priority: 200,
          foundation: 'r2',
        ),
      );
      final checklist = Checklist(
        streamId: 's1',
        pairs: const [],
        state: ChecklistState.running,
      );

      final partial = concludeChecklistIfNominated(
        checklist: checklist,
        validList: ValidList(pairs: [rtp, rtcp]),
      );

      expect(partial.state, ChecklistState.running);

      final completed = concludeChecklistIfNominated(
        checklist: checklist,
        validList: ValidList(pairs: [rtp, rtcp.copyWith(nominated: true)]),
      );

      expect(completed.state, ChecklistState.completed);
    });

    test('marks checklist Completed when all components nominated', () {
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
      final checklist = Checklist(
        streamId: 's1',
        pairs: const [],
        state: ChecklistState.running,
      );

      final concluded = concludeChecklistIfNominated(
        checklist: checklist,
        validList: ValidList(pairs: [pair]),
      );

      expect(concluded.state, ChecklistState.completed);
    });
  });

  group('resolveSelectedPair', () {
    test('with ice2 returns first nominated pair', () {
      final first = CandidatePair(
        local: testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 1,
          priority: 100,
          foundation: 'l1',
        ),
        remote: testCandidate(
          host: '192.0.2.1',
          port: 5000,
          componentId: 1,
          priority: 100,
          foundation: 'r1',
        ),
        nominated: true,
      );
      final second = CandidatePair(
        local: testCandidate(
          host: '10.0.0.2',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'l2',
        ),
        remote: testCandidate(
          host: '192.0.2.2',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'r2',
        ),
        nominated: true,
      );

      final selected = resolveSelectedPair(
        validList: ValidList(pairs: [first, second]),
        componentId: 1,
        localRole: IceRole.controlling,
        iceOptions: {IceOptions.ice2},
      );

      expect(selected, first);
    });

    test('without ice2 picks highest priority among nominated', () {
      final first = CandidatePair(
        local: testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 1,
          priority: 100,
          foundation: 'l1',
        ),
        remote: testCandidate(
          host: '192.0.2.1',
          port: 5000,
          componentId: 1,
          priority: 100,
          foundation: 'r1',
        ),
        nominated: true,
      );
      final second = CandidatePair(
        local: testCandidate(
          host: '10.0.0.2',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'l2',
        ),
        remote: testCandidate(
          host: '192.0.2.2',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'r2',
        ),
        nominated: true,
      );

      final selected = resolveSelectedPair(
        validList: ValidList(pairs: [first, second]),
        componentId: 1,
        localRole: IceRole.controlling,
        iceOptions: const {},
      );

      expect(selected?.local.address.host, '10.0.0.2');
    });
  });

  group('concludeChecklistSet', () {
    test('completes each stream when its valid list fully nominated', () {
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
      final set = ChecklistSet(
        checklists: [
          Checklist(
            streamId: 'audio',
            state: ChecklistState.running,
            pairs: [],
          ),
          Checklist(
            streamId: 'video',
            state: ChecklistState.running,
            pairs: [],
          ),
        ],
      );
      final validLists = ValidListSet(
        lists: {
          'audio': ValidList(pairs: [pair]),
          'video': ValidList(pairs: [pair]),
        },
      );

      final concluded = concludeChecklistSet(
        checklistSet: set,
        validListSet: validLists,
      );

      expect(
        concluded.checklists.every((c) => c.state == ChecklistState.completed),
        isTrue,
      );
    });
  });

  group('computeSessionStateAfterNomination', () {
    test('session stays Running when checklists mixed (§8.1.2 R12)', () {
      final set = ChecklistSet(
        checklists: [
          Checklist(streamId: 's1', state: ChecklistState.completed, pairs: []),
          Checklist(streamId: 's2', state: ChecklistState.running, pairs: []),
        ],
      );

      expect(computeSessionStateAfterNomination(set), IceSessionState.running);
    });

    test('session Completed when all checklists completed', () {
      final set = ChecklistSet(
        checklists: [
          Checklist(streamId: 's1', state: ChecklistState.completed, pairs: []),
        ],
      );

      expect(
        computeSessionStateAfterNomination(set),
        IceSessionState.completed,
      );
    });
  });
}
