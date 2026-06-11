import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §9 — ICE Restarts

void main() {
  group('rotateIceCredentials', () {
    test('changes both ufrag and password', () {
      const previous = IceCredentials(
        usernameFragment: 'abc',
        password: 'secret',
      );
      final next = rotateIceCredentials(previous);
      expect(next.usernameFragment, isNot(previous.usernameFragment));
      expect(next.password, isNot(previous.password));
    });
  });

  group('performIceRestart', () {
    test('flushes valid lists and resets session to Running', () {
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

      final outcome = performIceRestart(
        IceRestartInput(
          streamIds: ['s1'],
          localCredentials: const IceCredentials(
            usernameFragment: 'old',
            password: 'oldpass',
          ),
          localRole: IceRole.controlling,
          tiebreaker: 1,
          localImplementation: IceImplementation.full,
          peerImplementation: IceImplementation.full,
          isInitiator: true,
          previousSelectedPairs: {
            's1': {1: pair},
          },
        ),
      );

      expect(outcome.sessionState, IceSessionState.running);
      expect(outcome.validListSet.lists, isEmpty);
      expect(outcome.checklistSet.checklists.first.pairs, isEmpty);
      expect(
        outcome.checklistSet.checklists.first.state,
        ChecklistState.running,
      );
      expect(outcome.triggeredQueues['s1']!.isEmpty, isTrue);
      expect(outcome.schedulerState.initialCheckPerformed, isFalse);
      expect(outcome.preservedSelectedPairs['s1']![1], pair);
      expect(outcome.localRole, IceRole.controlling);
    });

    test('preserves role when criteria not met', () {
      final outcome = performIceRestart(
        IceRestartInput(
          streamIds: ['s1'],
          localCredentials: const IceCredentials(
            usernameFragment: 'u',
            password: 'p',
          ),
          localRole: IceRole.controlled,
          tiebreaker: 5,
          localImplementation: IceImplementation.full,
          peerImplementation: IceImplementation.full,
          isInitiator: false,
        ),
      );

      expect(outcome.localRole, IceRole.controlled);
      expect(outcome.newTiebreaker, isNot(5));
    });

    test('redetermines role when switching full to lite against full peer', () {
      final outcome = performIceRestart(
        IceRestartInput(
          streamIds: ['s1'],
          localCredentials: const IceCredentials(
            usernameFragment: 'u',
            password: 'p',
          ),
          localRole: IceRole.controlling,
          tiebreaker: 1,
          localImplementation: IceImplementation.full,
          newLocalImplementation: IceImplementation.lite,
          peerImplementation: IceImplementation.full,
          isInitiator: true,
        ),
      );

      expect(outcome.localRole, IceRole.controlled);
    });

    test('collects In-Progress pairs for cancellation (§9)', () {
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
      final inProgress = CandidatePair(
        local: local,
        remote: remote,
        state: PairState.inProgress,
      );
      final waitingRemote = testCandidate(
        host: '192.0.2.2',
        port: 5000,
        componentId: 1,
        priority: 200,
        foundation: 'r2',
      );
      final waiting = CandidatePair(
        local: local,
        remote: waitingRemote,
        state: PairState.waiting,
      );
      final checklistSet = ChecklistSet(
        checklists: [
          Checklist(
            streamId: 's1',
            pairs: [inProgress, waiting],
            state: ChecklistState.running,
          ),
        ],
      );

      final outcome = performIceRestart(
        IceRestartInput(
          streamIds: ['s1'],
          localCredentials: const IceCredentials(
            usernameFragment: 'u',
            password: 'p',
          ),
          localRole: IceRole.controlling,
          tiebreaker: 1,
          localImplementation: IceImplementation.full,
          peerImplementation: IceImplementation.full,
          isInitiator: true,
          checklistSetBeforeRestart: checklistSet,
        ),
      );

      expect(outcome.cancelledInProgress, [inProgress]);
      expect(outcome.checklistSet.checklists.first.pairs, isEmpty);
    });
  });

  group('countOverlappingCandidateAddresses', () {
    test('detects partial overlap (§9 R3)', () {
      final previous = [
        testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'a',
        ),
        testCandidate(
          host: '10.0.0.2',
          port: 5000,
          componentId: 1,
          priority: 200,
          foundation: 'b',
        ),
      ];
      final next = [
        testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'a2',
        ),
        testCandidate(
          host: '10.0.0.3',
          port: 5000,
          componentId: 1,
          priority: 100,
          foundation: 'c',
        ),
      ];

      expect(
        countOverlappingCandidateAddresses(previous: previous, next: next),
        1,
      );
    });

    test('returns zero when no addresses reused', () {
      final previous = [
        testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'a',
        ),
      ];
      final next = [
        testCandidate(
          host: '10.0.0.2',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'b',
        ),
      ];

      expect(
        countOverlappingCandidateAddresses(previous: previous, next: next),
        0,
      );
    });
  });

  group('collectInProgressPairs', () {
    test('returns only In-Progress pairs', () {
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
        state: PairState.inProgress,
      );
      final set = ChecklistSet(
        checklists: [
          Checklist(
            streamId: 's1',
            pairs: [pair],
            state: ChecklistState.running,
          ),
        ],
      );

      expect(collectInProgressPairs(set), [pair]);
    });
  });

  group('IceAgent restart re-gather', () {
    test('regatherCandidates updates local candidates (§9)', () async {
      var state = IceAgent.bootstrap.createInitialState(
        const IceAgentConfig(
          streamIds: ['s1'],
          localImplementation: IceImplementation.full,
          peerImplementation: IceImplementation.full,
          isInitiator: true,
        ),
      );
      final restarted = IceAgent.restart.perform(state: state);

      state = await IceAgent.restart.regatherCandidates(
        state: restarted.state,
        input: const FullGatherInput(
          hostInput: HostGatherInput(hosts: ['10.0.0.1'], componentIds: [1]),
        ),
      );

      expect(state.localCandidates, isNotEmpty);
      expect(state.localCandidates.first.type, CandidateType.host);
    });

    test(
      'restartAndRegather allows overlapping local addresses (§9 R3)',
      () async {
        const sharedHost = '10.0.0.1';
        var state = IceAgent.bootstrap.createInitialState(
          IceAgentConfig(
            streamIds: const ['s1'],
            localImplementation: IceImplementation.full,
            peerImplementation: IceImplementation.full,
            isInitiator: true,
            localCandidates: [
              testCandidate(
                host: sharedHost,
                port: 5000,
                componentId: 1,
                priority: 300,
                foundation: 'before',
              ),
            ],
          ),
        );
        final remote = [
          testCandidate(
            host: '192.0.2.1',
            port: 5000,
            componentId: 1,
            priority: 300,
            foundation: 'r',
          ),
        ];
        state = IceAgent.bootstrap.beginConnectivityChecks(
          state: state,
          remoteByStream: {'s1': remote},
        );
        final beforeRestart = List<Candidate>.of(state.localCandidates);

        final result = await IceAgent.restart.restartAndRegather(
          state: state,
          gatherInput: const FullGatherInput(
            hostInput: HostGatherInput(hosts: [sharedHost], componentIds: [1]),
          ),
        );

        expect(
          countOverlappingCandidateAddresses(
            previous: beforeRestart,
            next: result.state.localCandidates,
          ),
          greaterThan(0),
        );
        expect(result.state.sessionState, IceSessionState.running);
        expect(result.state.validListSet.lists, isEmpty);
        expect(
          result.state.localCredentials.usernameFragment,
          isNot(state.localCredentials.usernameFragment),
        );

        final resumed = IceAgent.bootstrap.beginConnectivityChecks(
          state: result.state,
          remoteByStream: {'s1': remote},
        );

        expect(resumed.checklistSet.checklists.first.pairs, isNotEmpty);
        expect(
          resumed.checklistSet.checklists.first.state,
          ChecklistState.running,
        );
      },
    );

    test('restartAndRegather combines flush and gather (§9)', () async {
      var state = IceAgent.bootstrap.createInitialState(
        IceAgentConfig(
          streamIds: const ['s1'],
          localImplementation: IceImplementation.full,
          peerImplementation: IceImplementation.full,
          isInitiator: true,
          localCandidates: [
            testCandidate(
              host: '192.0.2.5',
              port: 5000,
              componentId: 1,
              priority: 300,
              foundation: 'old',
            ),
          ],
        ),
      );

      final result = await IceAgent.restart.restartAndRegather(
        state: state,
        gatherInput: const FullGatherInput(
          hostInput: HostGatherInput(hosts: ['10.0.0.2'], componentIds: [1]),
        ),
      );

      expect(result.state.localCandidates.first.address.host, '10.0.0.2');
      expect(
        result.state.localCredentials.usernameFragment,
        isNot(state.localCredentials.usernameFragment),
      );
    });
  });
}
