import 'dart:typed_data';

import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §14 / §6.1.4 — TaTimer and RTO tracker

void main() {
  final t0 = DateTime.utc(2020, 1, 1, 12);

  group('TaTimer', () {
    test('not due before first recordTick', () {
      final timer = TaTimer();
      expect(timer.isDue(t0), isFalse);
      expect(timer.timeUntilDue(t0), defaultTa);
    });

    test('due after Ta elapsed', () {
      final timer = TaTimer()..recordTick(t0);
      expect(timer.isDue(t0.add(defaultTa)), isTrue);
      expect(timer.isDue(t0.add(const Duration(milliseconds: 49))), isFalse);
    });

    test('reset clears last tick', () {
      final timer = TaTimer()
        ..recordTick(t0)
        ..reset();
      expect(timer.isDue(t0.add(defaultTa)), isFalse);
    });
  });

  group('ConnectivityRtoTracker', () {
    test('expires pending after RTO', () {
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
      final set = buildChecklistSet(
        streams: [
          ChecklistStreamInput(
            streamId: 's1',
            local: [local],
            remote: [remote],
          ),
        ],
        localRole: IceRole.controlling,
      );
      final initialized = initializePairStates(
        set: set,
        localRole: IceRole.controlling,
      );
      final inProgress = initialized.checklists.first.pairs.first.copyWith(
        state: PairState.inProgress,
      );
      final checklistSet = ChecklistSet(
        checklists: [
          initialized.checklists.first.copyWith(pairs: [inProgress]),
        ],
      );

      final tracker = ConnectivityRtoTracker(ta: defaultTa, totalChecks: 1);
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

      tracker.register(pending: pending, checklistSet: checklistSet, now: t0);

      expect(
        tracker.collectExpired(t0.add(const Duration(milliseconds: 499))),
        isEmpty,
      );
      expect(tracker.collectExpired(t0.add(minRto)), [pending]);
    });
  });

  group('IceAgent Ta integration', () {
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

    test('initial check fires without Ta wait (§6.1.4.2)', () async {
      var state = IceAgent.bootstrap.createInitialState(
        IceAgentConfig(
          streamIds: const ['s1'],
          localImplementation: IceImplementation.full,
          peerImplementation: IceImplementation.full,
          isInitiator: true,
          localCandidates: [local],
        ),
      );
      state = IceAgent.bootstrap.beginConnectivityChecks(
        state: state,
        remoteByStream: {
          's1': [remote],
        },
      );

      final sent = <String>[];
      final checker = ConnectivityChecker(
        send: (request) async {
          sent.add('${request.from.host}->${request.to.host}');
        },
      );
      final timer = TaTimer();
      final rtoTracker = ConnectivityRtoTracker(
        ta: defaultTa,
        totalChecks: countTotalConnectivityChecks(state.checklistSet),
      );

      final outcome = await IceAgent.scheduling.runInitialConnectivityCheck(
        AgentConnectivityCheckInput(
          state: state,
          checker: checker,
          remoteCredentials: const IceCredentials(
            usernameFragment: 'R',
            password: 'peer',
          ),
          taTimer: timer,
          rtoTracker: rtoTracker,
          now: t0,
        ),
      );

      expect(outcome, isNotNull);
      expect(sent, hasLength(1));
      expect(
        outcome!.state.checklistSet.checklists.first.pairs.first.state,
        PairState.inProgress,
      );
      expect(timer.isDue(t0), isFalse);
    });

    test('Ta tick sends next check when due', () async {
      final local2 = testCandidate(
        host: '10.0.0.2',
        port: 5001,
        componentId: 1,
        priority: 200,
        foundation: 'l2',
      );
      var state = IceAgent.bootstrap.createInitialState(
        IceAgentConfig(
          streamIds: const ['s1'],
          localImplementation: IceImplementation.full,
          peerImplementation: IceImplementation.full,
          isInitiator: true,
          localCandidates: [local, local2],
        ),
      );
      state = IceAgent.bootstrap.beginConnectivityChecks(
        state: state,
        remoteByStream: {
          's1': [remote],
        },
      );

      var sendCount = 0;
      final checker = ConnectivityChecker(send: (_) async => sendCount++);
      final timer = TaTimer();
      final rtoTracker = ConnectivityRtoTracker(
        ta: defaultTa,
        totalChecks: countTotalConnectivityChecks(state.checklistSet),
      );
      const remoteCreds = IceCredentials(
        usernameFragment: 'R',
        password: 'peer',
      );

      final initial = await IceAgent.scheduling.runInitialConnectivityCheck(
        AgentConnectivityCheckInput(
          state: state,
          checker: checker,
          remoteCredentials: remoteCreds,
          taTimer: timer,
          rtoTracker: rtoTracker,
          now: t0,
        ),
      );
      state = initial!.state;
      sendCount = 0;

      AgentConnectivityCheckInput checkInput({required DateTime now}) =>
          AgentConnectivityCheckInput(
            state: state,
            checker: checker,
            remoteCredentials: remoteCreds,
            taTimer: timer,
            rtoTracker: rtoTracker,
            now: now,
          );

      final beforeDue = await IceAgent.scheduling.runTaConnectivityCheck(
        checkInput(now: t0.add(const Duration(milliseconds: 10))),
      );
      expect(beforeDue.check, isNull);

      final due = await IceAgent.scheduling.runTaConnectivityCheck(
        checkInput(now: t0.add(defaultTa)),
      );
      expect(due.check, isNotNull);
      expect(sendCount, 1);
    });
  });
}
