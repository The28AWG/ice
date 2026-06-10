import 'dart:typed_data';

import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §7.3.2 — Lite STUN Server Procedures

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
    priority: 400,
    foundation: 'r',
  );

  group('handleLiteUseCandidate', () {
    test('constructs pair local=recv remote=source with nominated', () {
      final result = handleLiteUseCandidate(
        input: LiteUseCandidateInput(
          receivedOn: local.address,
          sourceAddress: remote.address,
          streamId: 's1',
          requestPriority: 999,
        ),
        state: StunServerState(
          checklistSet: const ChecklistSet(checklists: []),
          triggeredQueues: {},
          localCandidates: [local],
          remoteCandidates: [],
        ),
        localCandidates: [local],
      );

      expect(result, isNotNull);
      expect(result!.nominatedPair.local, local);
      expect(result.nominatedPair.remote.address, remote.address);
      expect(result.nominatedPair.remote.priority, 999);
      expect(result.nominatedPair.nominated, isTrue);
    });

    test('places pair on valid list directly', () {
      final result = handleLiteUseCandidate(
        input: LiteUseCandidateInput(
          receivedOn: local.address,
          sourceAddress: remote.address,
          streamId: 's1',
          requestPriority: 100,
        ),
        state: StunServerState(
          checklistSet: const ChecklistSet(checklists: []),
          triggeredQueues: {},
          localCandidates: [local],
          remoteCandidates: [],
        ),
        localCandidates: [local],
      );

      final valid = result!.state.validListSet.validListFor('s1');
      expect(valid.pairs, hasLength(1));
      expect(valid.pairs.first.nominated, isTrue);
    });

    test('concludes ICE via onLiteFullNominationAccepted', () {
      final result = handleLiteUseCandidate(
        input: LiteUseCandidateInput(
          receivedOn: local.address,
          sourceAddress: remote.address,
          streamId: 's1',
          requestPriority: 100,
        ),
        state: StunServerState(
          checklistSet: const ChecklistSet(checklists: []),
          triggeredQueues: {},
          localCandidates: [local],
          remoteCandidates: [],
        ),
        localCandidates: [local],
      );

      expect(result!.conclusion.sessionState, IceSessionState.completed);
      expect(result.conclusion.needsCandidateReexchange, isFalse);
    });

    test('returns null when local candidate not found', () {
      expect(
        handleLiteUseCandidate(
          input: LiteUseCandidateInput(
            receivedOn: const TransportAddress(host: '10.0.0.9', port: 5000),
            sourceAddress: remote.address,
            streamId: 's1',
            requestPriority: 100,
          ),
          state: StunServerState(
            checklistSet: const ChecklistSet(checklists: []),
            triggeredQueues: {},
            localCandidates: [local],
            remoteCandidates: [],
          ),
          localCandidates: [local],
        ),
        isNull,
      );
    });
  });

  group('handleIncomingBindingRequest lite path', () {
    test('USE-CANDIDATE does not enqueue triggered checks', () {
      const txId = [9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9];
      final request = buildConnectivityBindingRequest(
        ConnectivityBindingRequest(
          pair: CandidatePair(local: remote, remote: local),
          localRole: IceRole.controlling,
          localCredentials: const IceCredentials(
            usernameFragment: 'R',
            password: 'peerpass',
          ),
          remoteCredentials: const IceCredentials(
            usernameFragment: 'L',
            password: 'localpass',
          ),
          tiebreaker: 1,
          nominate: true,
          transactionId: Uint8List.fromList(txId),
        ),
      );

      final queues = createTriggeredQueues(['s1']);
      final outcome = handleIncomingBindingRequest(
        context: IncomingBindingContext(
          packet: request,
          receivedOn: local.address,
          sourceAddress: remote.address,
          mappedAddress: remote.address,
          streamId: 's1',
          localRole: IceRole.controlled,
          tiebreaker: 2,
          localCredentials: const IceCredentials(
            usernameFragment: 'L',
            password: 'localpass',
          ),
          remoteCredentials: const IceCredentials(
            usernameFragment: 'R',
            password: 'peerpass',
          ),
          implementation: IceImplementation.lite,
          acceptNomination: true,
        ),
        state: StunServerState(
          checklistSet: const ChecklistSet(checklists: []),
          triggeredQueues: queues,
          localCandidates: [local],
          remoteCandidates: [],
        ),
      );

      expect(outcome, isNotNull);
      expect(queues['s1']!.length, 0);
      expect(outcome!.liteConclusion, isNotNull);
      expect(outcome.liteConclusion!.sessionState, IceSessionState.completed);
      expect(
        outcome.state.validListSet.validListFor('s1').pairs.first.nominated,
        isTrue,
      );
    });

    test('rejects USE-CANDIDATE when MESSAGE-INTEGRITY invalid (§7.3 R5)', () {
      const txId = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1];
      final request = buildConnectivityBindingRequest(
        ConnectivityBindingRequest(
          pair: CandidatePair(local: remote, remote: local),
          localRole: IceRole.controlling,
          localCredentials: const IceCredentials(
            usernameFragment: 'R',
            password: 'peerpass',
          ),
          remoteCredentials: const IceCredentials(
            usernameFragment: 'L',
            password: 'localpass',
          ),
          tiebreaker: 1,
          nominate: true,
          transactionId: Uint8List.fromList(txId),
        ),
      );

      final outcome = handleIncomingBindingRequest(
        context: IncomingBindingContext(
          packet: request,
          receivedOn: local.address,
          sourceAddress: remote.address,
          mappedAddress: remote.address,
          streamId: 's1',
          localRole: IceRole.controlled,
          tiebreaker: 2,
          localCredentials: const IceCredentials(
            usernameFragment: 'L',
            password: 'wrong-password',
          ),
          remoteCredentials: const IceCredentials(
            usernameFragment: 'R',
            password: 'peerpass',
          ),
          implementation: IceImplementation.lite,
          acceptNomination: true,
          peerAnswerReceived: true,
        ),
        state: StunServerState(
          checklistSet: const ChecklistSet(checklists: []),
          triggeredQueues: {},
          localCandidates: [local],
          remoteCandidates: [],
        ),
      );

      expect(outcome, isNull);
    });

    test('does not nominate when acceptNomination is false', () {
      const txId = [2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2];
      final request = buildConnectivityBindingRequest(
        ConnectivityBindingRequest(
          pair: CandidatePair(local: remote, remote: local),
          localRole: IceRole.controlling,
          localCredentials: const IceCredentials(
            usernameFragment: 'R',
            password: 'peerpass',
          ),
          remoteCredentials: const IceCredentials(
            usernameFragment: 'L',
            password: 'localpass',
          ),
          tiebreaker: 1,
          nominate: true,
          transactionId: Uint8List.fromList(txId),
        ),
      );

      final outcome = handleIncomingBindingRequest(
        context: IncomingBindingContext(
          packet: request,
          receivedOn: local.address,
          sourceAddress: remote.address,
          mappedAddress: remote.address,
          streamId: 's1',
          localRole: IceRole.controlled,
          tiebreaker: 2,
          localCredentials: const IceCredentials(
            usernameFragment: 'L',
            password: 'localpass',
          ),
          remoteCredentials: const IceCredentials(
            usernameFragment: 'R',
            password: 'peerpass',
          ),
          implementation: IceImplementation.lite,
          acceptNomination: false,
        ),
        state: StunServerState(
          checklistSet: const ChecklistSet(checklists: []),
          triggeredQueues: {},
          localCandidates: [local],
          remoteCandidates: [],
        ),
      );

      expect(outcome, isNotNull);
      expect(outcome!.liteConclusion, isNull);
      expect(outcome.rejectNomination, isTrue);
      expect(outcome.state.validListSet.validListFor('s1').pairs, isEmpty);
    });
  });

  group('shouldHandleLiteUseCandidate', () {
    test('requires USE-CANDIDATE, accept and controlled role', () {
      expect(
        shouldHandleLiteUseCandidate(
          useCandidate: true,
          acceptNomination: true,
          isControlled: true,
        ),
        isTrue,
      );
      expect(
        shouldHandleLiteUseCandidate(
          useCandidate: true,
          acceptNomination: true,
          isControlled: false,
        ),
        isFalse,
      );
    });
  });
}
