import 'dart:typed_data';

import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';
import '../fixtures/stun_test_helpers.dart';

// RFC 8445 §7.3.1.4 — Triggered Checks

void main() {
  late Candidate local;
  late Candidate remote;
  late CandidatePair pair;
  late ChecklistSet set;

  setUp(() {
    local = testCandidate(
      host: '10.0.0.1',
      port: 5000,
      componentId: 1,
      priority: 300,
      foundation: 'l',
    );
    remote = testCandidate(
      host: '192.0.2.1',
      port: 5000,
      componentId: 1,
      priority: 300,
      foundation: 'r',
    );
    pair = CandidatePair(local: local, remote: remote);
    set = buildChecklistSet(
      streams: [
        ChecklistStreamInput(streamId: 's1', local: [local], remote: [remote]),
      ],
      localRole: IceRole.controlling,
    );
  });

  test('constructTriggeredPair uses host local, not srflx', () {
    final srflx = testCandidate(
      host: '203.0.113.1',
      port: 5000,
      componentId: 1,
      priority: 200,
      foundation: 's',
      type: CandidateType.serverReflexive,
    );
    final triggered = constructTriggeredPair(
      localCandidates: [local, srflx],
      remoteCandidate: remote,
      receivedOn: local.base,
      viaRelay: false,
    );
    expect(triggered?.local.type, isNot(CandidateType.serverReflexive));
    expect(triggered?.local.address.host, '10.0.0.1');
  });

  test('Succeeded pair does nothing', () {
    final succeeded = pair.copyWith(state: PairState.succeeded);
    final checklist = set.checklists.first.copyWith(pairs: [succeeded]);
    final checklistSet = ChecklistSet(checklists: [checklist]);
    final queue = TriggeredCheckQueue();

    final outcome = scheduleTriggeredCheck(
      TriggeredCheckSchedule(
        checklistSet: checklistSet,
        streamId: 's1',
        pair: succeeded,
        localRole: IceRole.controlling,
        queue: queue,
      ),
    );

    expect(outcome.nothingToDo, isTrue);
    expect(queue.isEmpty, isTrue);
  });

  test('In-Progress pair cancels and enqueues triggered', () {
    final inProgress = pair.copyWith(state: PairState.inProgress);
    final checklist = set.checklists.first.copyWith(pairs: [inProgress]);
    final checklistSet = ChecklistSet(checklists: [checklist]);
    final queue = TriggeredCheckQueue();

    final outcome = scheduleTriggeredCheck(
      TriggeredCheckSchedule(
        checklistSet: checklistSet,
        streamId: 's1',
        pair: inProgress,
        localRole: IceRole.controlling,
        queue: queue,
      ),
    );

    expect(outcome.cancelInProgress, isTrue);
    expect(queue.length, 1);
    expect(
      outcome.checklistSet.checklists.first.pairs.first.state,
      PairState.waiting,
    );
  });

  test('Failed pair re-evaluates checklist to Running', () {
    final failed = pair.copyWith(state: PairState.failed);
    final checklist = set.checklists.first.copyWith(
      pairs: [failed],
      state: ChecklistState.failed,
    );
    final checklistSet = ChecklistSet(checklists: [checklist]);
    final queue = TriggeredCheckQueue();

    final outcome = scheduleTriggeredCheck(
      TriggeredCheckSchedule(
        checklistSet: checklistSet,
        streamId: 's1',
        pair: failed,
        localRole: IceRole.controlling,
        queue: queue,
      ),
    );

    expect(outcome.checklistSet.checklists.first.state, ChecklistState.running);
    expect(
      outcome.checklistSet.checklists.first.pairs.first.state,
      PairState.waiting,
    );
  });

  test('pair not on checklist is inserted and enqueued', () {
    final newRemote = testCandidate(
      host: '203.0.113.5',
      port: 5000,
      componentId: 1,
      priority: 250,
      foundation: 'pr',
      type: CandidateType.peerReflexive,
    );
    final newPair = CandidatePair(local: local, remote: newRemote);
    final queue = TriggeredCheckQueue();

    final outcome = scheduleTriggeredCheck(
      TriggeredCheckSchedule(
        checklistSet: set,
        streamId: 's1',
        pair: newPair,
        localRole: IceRole.controlling,
        queue: queue,
      ),
    );

    expect(outcome.checklistSet.checklists.first.pairs.length, 2);
    expect(queue.length, 1);
  });

  group('cancelInProgressCheck', () {
    // RFC 8445 §7.3.1.4 — cancel in-progress tx without failure on timeout
    test('cancelled pending is not failed on RTO expiry', () {
      var agentState = IceAgent.bootstrap.createInitialState(
        IceAgentConfig(
          streamIds: const ['s1'],
          localImplementation: IceImplementation.full,
          peerImplementation: IceImplementation.full,
          isInitiator: true,
          localCandidates: [local],
        ),
      );
      agentState = IceAgent.bootstrap.beginConnectivityChecks(
        state: agentState,
        remoteByStream: {
          's1': [remote],
        },
      );

      final inProgress = pair.copyWith(state: PairState.inProgress);
      final checklistSet = ChecklistSet(
        checklists: [
          agentState.checklistSet.checklists.first.copyWith(
            pairs: [inProgress],
          ),
        ],
      );
      agentState = copyAgentState(
        agentState,
        AgentStateCopy(
          lists: AgentListsCopy(checklistSet: checklistSet),
          session: AgentSessionCopy(
            sessionState: computeIceSessionState(checklistSet),
          ),
        ),
      );

      final pending = PendingConnectivityCheck(
        streamId: 's1',
        pair: inProgress,
        requestSource: local.base,
        requestDestination: remote.address,
        transactionId: Uint8List.fromList([
          1,
          2,
          3,
          4,
          5,
          6,
          7,
          8,
          9,
          10,
          11,
          12,
        ]),
        requestPriority: 1000,
      );

      final tracker = ConnectivityRtoTracker(ta: defaultTa, totalChecks: 1);
      final inFlight = InFlightCheckRegistry();
      final t0 = DateTime.utc(2020, 1, 1);

      tracker.register(pending: pending, checklistSet: checklistSet, now: t0);
      inFlight
        ..register(pending)
        ..cancelPair(streamId: 's1', pair: inProgress);

      final next = applyAgentRtoTimeouts(
        state: agentState,
        rtoTracker: tracker,
        now: t0.add(minRto),
        inFlight: inFlight,
      );

      expect(
        next.checklistSet.checklists.first.pairs.first.state,
        PairState.inProgress,
      );
      expect(tracker.pendingChecks, isEmpty);
    });

    test('ConnectivityChecker invokes cancel callback', () {
      final inFlight = InFlightCheckRegistry();
      PendingConnectivityCheck? cancelled;
      final checker = ConnectivityChecker(
        send: noopStunSend,
        inFlight: inFlight,
        onInProgressCancelled: (p) => cancelled = p,
      );
      final pending = PendingConnectivityCheck(
        streamId: 's1',
        pair: pair,
        requestSource: local.base,
        requestDestination: remote.address,
        transactionId: Uint8List.fromList([
          1,
          2,
          3,
          4,
          5,
          6,
          7,
          8,
          9,
          10,
          11,
          12,
        ]),
        requestPriority: 1000,
      );
      inFlight.register(pending);

      cancelInProgressCheck(checker, streamId: 's1', pair: pair);

      expect(cancelled, pending);
      expect(inFlight.isCancelled(pending), isTrue);
    });
  });
}
