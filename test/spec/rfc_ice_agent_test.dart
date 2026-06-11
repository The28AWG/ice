import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §6 / §9 — IceAgent facade

void main() {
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

  group('IceAgent.createInitialState', () {
    test('initiator full+full is controlling', () {
      final state = IceAgent.bootstrap.createInitialState(
        const IceAgentConfig(
          streamIds: ['s1'],
          localImplementation: IceImplementation.full,
          peerImplementation: IceImplementation.full,
          isInitiator: true,
          localCandidates: [],
        ),
      );

      expect(state.localRole, IceRole.controlling);
      expect(state.sessionState, IceSessionState.running);
      expect(state.checklistSet.checklists, hasLength(1));
    });
  });

  group('IceAgent.beginConnectivityChecks', () {
    test('builds checklist pairs from local and remote', () {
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

      expect(state.checklistSet.checklists.first.pairs, isNotEmpty);
      expect(state.schedulerState.triggeredQueues['s1'], isNotNull);
    });
  });

  group('IceAgent.restart', () {
    test('flushes state and preserves nominated pairs (§9)', () {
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

      final nominated = CandidatePair(
        local: local,
        remote: remote,
        nominated: true,
      );
      state = copyAgentState(
        state,
        AgentStateCopy(
          lists: AgentListsCopy(
            validListSet: ValidListSet(
              lists: {
                's1': ValidList(pairs: [nominated]),
              },
            ),
          ),
        ),
      );

      final restarted = IceAgent.restart.perform(state: state);

      expect(restarted.state.sessionState, IceSessionState.running);
      expect(restarted.state.validListSet.lists, isEmpty);
      expect(restarted.state.checklistSet.checklists.first.pairs, isEmpty);
      expect(
        restarted.state.localCredentials.usernameFragment,
        isNot(state.localCredentials.usernameFragment),
      );
      expect(restarted.state.preservedSelectedPairs['s1']![1], nominated);
    });
  });

  group('IceAgent.onChecklistStateChanged', () {
    test('updates session state when checklist completes (§6.1.3)', () {
      final state = IceAgent.bootstrap.createInitialState(
        const IceAgentConfig(
          streamIds: ['s1'],
          localImplementation: IceImplementation.full,
          peerImplementation: IceImplementation.full,
          isInitiator: true,
        ),
      );

      final completed = ChecklistSet(
        checklists: [
          Checklist(
            streamId: 's1',
            pairs: const [],
            state: ChecklistState.completed,
          ),
        ],
      );

      final updated = IceAgent.lifecycle.onChecklistStateChanged(
        state: state,
        checklistSet: completed,
      );

      expect(updated.sessionState, IceSessionState.completed);
    });
  });
}
