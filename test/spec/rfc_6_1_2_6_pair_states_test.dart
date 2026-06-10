import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §6.1.2.6 — Computing Candidate Pair States

void main() {
  group('initializePairStates', () {
    test('buildChecklist leaves pairs Frozen before init (§6.1.2.6 R1)', () {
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
      final checklist = buildChecklist(
        ChecklistBuildInput(
          streamId: 's1',
          local: [local],
          remote: [remote],
          localRole: IceRole.controlling,
        ),
      );

      expect(
        checklist.pairs.every((p) => p.state == PairState.frozen),
        isTrue,
      );
    });

    test('foundation Waiting in first checklist keeps later checklist Frozen '
        '(§6.1.2.6 R4, Table 1)', () {
      final local = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'f1',
      );
      final remote = testCandidate(
        host: '192.0.2.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'f1',
      );
      final localF4 = testCandidate(
        host: '10.0.0.2',
        port: 5000,
        componentId: 1,
        priority: 200,
        foundation: 'f4',
      );
      final remoteF4 = testCandidate(
        host: '192.0.2.2',
        port: 5000,
        componentId: 1,
        priority: 200,
        foundation: 'f4',
      );
      final set = buildChecklistSet(
        streams: [
          ChecklistStreamInput(
            streamId: 'm1',
            local: [local],
            remote: [remote],
          ),
          ChecklistStreamInput(
            streamId: 'm2',
            local: [local, localF4],
            remote: [remote, remoteF4],
          ),
        ],
        localRole: IceRole.controlling,
      );
      const sharedFoundation = 'f1:f1';

      final m1Shared = set.checklists.first.pairs.firstWhere(
        (p) => computePairFoundation(p) == sharedFoundation,
      );
      final m2Shared = set.checklists[1].pairs.firstWhere(
        (p) => computePairFoundation(p) == sharedFoundation,
      );
      final m2F4 = set.checklists[1].pairs.firstWhere(
        (p) => computePairFoundation(p) == 'f4:f4',
      );

      expect(m1Shared.state, PairState.waiting);
      expect(m2Shared.state, PairState.frozen);
      expect(m2F4.state, PairState.waiting);
    });

    test('one Waiting per pair foundation across checklist set', () {
      final localA = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'la',
      );
      final remoteA = testCandidate(
        host: '192.0.2.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'ra',
      );
      final localB = testCandidate(
        host: '10.0.0.1',
        port: 5001,
        componentId: 1,
        priority: 200,
        foundation: 'lb',
      );
      final remoteB = testCandidate(
        host: '192.0.2.1',
        port: 5001,
        componentId: 1,
        priority: 200,
        foundation: 'rb',
      );

      final set = buildChecklistSet(
        streams: [
          ChecklistStreamInput(
            streamId: 'm1',
            local: [localA, localB],
            remote: [remoteA, remoteB],
          ),
          ChecklistStreamInput(
            streamId: 'm2',
            local: [localA],
            remote: [remoteA],
          ),
        ],
        localRole: IceRole.controlling,
      );

      final foundationA = computePairFoundation(
        set.checklists.first.pairs.first,
      );
      var waitingCountA = 0;
      for (final checklist in set.checklists) {
        for (final pair in checklist.pairs) {
          if (computePairFoundation(pair) == foundationA &&
              pair.state == PairState.waiting) {
            waitingCountA++;
          }
        }
      }

      expect(waitingCountA, 1);
      expect(
        set.checklists.every((c) => c.state == ChecklistState.running),
        isTrue,
      );
    });
  });

  group('pair state transitions', () {
    late ChecklistSet set;
    late CandidatePair target;

    setUp(() {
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
      set = buildChecklistSet(
        streams: [
          ChecklistStreamInput(
            streamId: 's1',
            local: [local],
            remote: [remote],
          ),
        ],
        localRole: IceRole.controlling,
      );
      target = set.checklists.first.pairs.firstWhere(
        (p) => p.state == PairState.waiting,
      );
    });

    test('onCheckSent moves Waiting to InProgress', () {
      final updated = onCheckSent(set: set, streamId: 's1', target: target);
      final pair = updated.checklists.first.pairs.firstWhere(
        (p) => p.local == target.local,
      );
      expect(pair.state, PairState.inProgress);
    });

    test('onCheckSucceeded moves to Succeeded', () {
      var current = onCheckSent(set: set, streamId: 's1', target: target);
      current = onCheckSucceeded(set: current, streamId: 's1', target: target);
      final pair = current.checklists.first.pairs.firstWhere(
        (p) => p.local == target.local,
      );
      expect(pair.state, PairState.succeeded);
    });

    test('onCheckFailed moves to Failed', () {
      var current = onCheckSent(set: set, streamId: 's1', target: target);
      current = onCheckFailed(set: current, streamId: 's1', target: target);
      final pair = current.checklists.first.pairs.firstWhere(
        (p) => p.local == target.local,
      );
      expect(pair.state, PairState.failed);
    });

    test('onCheckSent ignores Frozen pair (no undocumented transition)', () {
      final frozen = set.checklists.first.pairs
          .firstWhere((p) => p.state == PairState.frozen, orElse: () => target)
          .copyWith(state: PairState.frozen);
      final frozenSet = ChecklistSet(
        checklists: [
          set.checklists.first.copyWith(pairs: [frozen]),
        ],
      );

      final updated = onCheckSent(
        set: frozenSet,
        streamId: 's1',
        target: frozen,
      );

      expect(
        updated.checklists.first.pairs.first.state,
        PairState.frozen,
      );
    });

    test('Failed is terminal', () {
      var current = onCheckSent(set: set, streamId: 's1', target: target);
      current = onCheckFailed(set: current, streamId: 's1', target: target);
      final failed = current.checklists.first.pairs.firstWhere(
        (p) => p.local == target.local,
      );

      final afterResend = onCheckSent(
        set: current,
        streamId: 's1',
        target: failed,
      );
      final afterSuccess = markPairSucceeded(
        set: afterResend,
        streamId: 's1',
        target: failed,
      );
      final afterRetryFail = onCheckFailed(
        set: afterSuccess,
        streamId: 's1',
        target: failed,
      );

      expect(
        afterRetryFail.checklists.first.pairs.first.state,
        PairState.failed,
      );
    });

    test('Succeeded does not roll back without restart', () {
      var current = onCheckSent(set: set, streamId: 's1', target: target);
      current = onCheckSucceeded(
        set: current,
        streamId: 's1',
        target: target,
      );
      final succeeded = current.checklists.first.pairs.firstWhere(
        (p) => p.local == target.local,
      );

      final afterFail = onCheckFailed(
        set: current,
        streamId: 's1',
        target: succeeded,
      );
      final afterResend = markPairInProgress(
        set: afterFail,
        streamId: 's1',
        target: succeeded,
      );

      expect(
        afterResend.checklists.first.pairs.first.state,
        PairState.succeeded,
      );
    });

    test('onCheckSucceeded unfreezes same foundation across checklist set '
        '(§7.2.5.3.3)', () {
      final local = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'shared',
      );
      final remote = testCandidate(
        host: '192.0.2.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'r',
      );
      final remoteVideo = testCandidate(
        host: '192.0.2.2',
        port: 5000,
        componentId: 1,
        priority: 250,
        foundation: 'r',
      );
      final multi = buildChecklistSet(
        streams: [
          ChecklistStreamInput(
            streamId: 'audio',
            local: [local],
            remote: [remote],
          ),
          ChecklistStreamInput(
            streamId: 'video',
            local: [local],
            remote: [remoteVideo],
          ),
        ],
        localRole: IceRole.controlling,
      );
      final waiting = multi.checklists.first.pairs.first.copyWith(
        state: PairState.inProgress,
      );
      final frozenSibling = multi.checklists[1].pairs.first;
      expect(frozenSibling.state, PairState.frozen);
      final inProgressSet = ChecklistSet(
        checklists: [
          multi.checklists.first.copyWith(pairs: [waiting]),
          multi.checklists[1],
        ],
      );

      final updated = onCheckSucceeded(
        set: inProgressSet,
        streamId: 'audio',
        target: waiting,
      );

      expect(
        updated.checklists[1].pairs.first.state,
        PairState.waiting,
      );
    });
  });
}
