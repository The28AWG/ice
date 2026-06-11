import 'dart:typed_data';

import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §6.1.4 / §7.2.5 / §7.3 / §12 — IceAgent connectivity wiring

void main() {
  const txId = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];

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

  IceAgentState preparedState() {
    var state = IceAgent.bootstrap.createInitialState(
      IceAgentConfig(
        streamIds: const ['s1'],
        localImplementation: IceImplementation.full,
        peerImplementation: IceImplementation.full,
        isInitiator: true,
        localCandidates: [local],
        credentials: const IceCredentials(
          usernameFragment: 'L',
          password: 'localpass',
        ),
      ),
    );
    return IceAgent.bootstrap.beginConnectivityChecks(
      state: state,
      remoteByStream: {
        's1': [remote],
      },
    );
  }

  group('IceAgent.pickNextConnectivityCheck', () {
    test('returns initial waiting pair (§6.1.4.2)', () {
      final state = preparedState();
      final scheduled = IceAgent.scheduling.pickNextConnectivityCheck(
        state: state,
      );

      expect(scheduled, isNotNull);
      expect(scheduled!.streamId, 's1');
      expect(scheduled.pair.state, PairState.waiting);
    });
  });

  group('IceAgent.applyBindingResponse', () {
    test('success updates checklist and valid list (§7.2.5)', () {
      var state = preparedState();
      final scheduled = IceAgent.scheduling.pickNextConnectivityCheck(
        state: state,
      )!;
      state = IceAgent.scheduling.markConnectivityCheckInProgress(
        state: state,
        scheduled: scheduled,
      );

      final pair = state.checklistSet.checklists.first.pairs.first;
      final pending = PendingConnectivityCheck(
        streamId: 's1',
        pair: pair,
        requestSource: local.base,
        requestDestination: remote.address,
        transactionId: Uint8List.fromList(txId),
        requestPriority: 1000,
      );

      final response = buildTestBindingSuccessResponse(
        transactionId: Uint8List.fromList(txId),
        mappedAddress: local.base,
      );

      state = IceAgent.binding.applyBindingResponse(
        state: state,
        input: IceAgentBindingResponseInput(
          pending: pending,
          responsePacket: response,
          responseSource: remote.address,
          responseDestination: local.base,
        ),
      );

      expect(
        state.checklistSet.checklists.first.pairs.first.state,
        PairState.succeeded,
      );
      expect(state.validListSet.validListFor('s1').pairs, isNotEmpty);
    });
  });

  group('IceAgent.handleIncomingBinding', () {
    test('responds to peer Binding request (§7.3)', () {
      var state = preparedState();
      final request = buildConnectivityBindingRequest(
        ConnectivityBindingRequest(
          pair: CandidatePair(local: remote, remote: local),
          localRole: IceRole.controlling,
          localCredentials: const IceCredentials(
            usernameFragment: 'R',
            password: 'peer',
          ),
          remoteCredentials: const IceCredentials(
            usernameFragment: 'L',
            password: 'localpass',
          ),
          tiebreaker: 1,
          transactionId: Uint8List.fromList(txId),
        ),
      );

      final result = IceAgent.incoming.handleIncomingBinding(
        state: state,
        context: IncomingBindingContext(
          packet: request,
          receivedOn: local.base,
          sourceAddress: remote.address,
          mappedAddress: remote.address,
          streamId: 's1',
          localRole: IceRole.controlled,
          tiebreaker: 99,
          localCredentials: state.localCredentials,
          remoteCredentials: const IceCredentials(
            usernameFragment: 'R',
            password: 'peer',
          ),
        ),
      );

      expect(result, isNotNull);
      expect(result!.responseSend.packet, isNotEmpty);
      expect(result.state.remoteCandidatesByStream['s1'], contains(remote));
    });

    test('responseSend includes DSCP when configured (§7.3)', () {
      final state = preparedState();
      final dscp = IceDscpMarking.tryCreate(46)!;
      final request = buildConnectivityBindingRequest(
        ConnectivityBindingRequest(
          pair: CandidatePair(local: remote, remote: local),
          localRole: IceRole.controlling,
          localCredentials: const IceCredentials(
            usernameFragment: 'R',
            password: 'peer',
          ),
          remoteCredentials: const IceCredentials(
            usernameFragment: 'L',
            password: 'localpass',
          ),
          tiebreaker: 1,
          transactionId: Uint8List.fromList(txId),
        ),
      );

      final result = IceAgent.incoming.handleIncomingBinding(
        state: state,
        context: IncomingBindingContext(
          packet: request,
          receivedOn: local.base,
          sourceAddress: remote.address,
          mappedAddress: remote.address,
          streamId: 's1',
          localRole: IceRole.controlled,
          tiebreaker: 99,
          localCredentials: state.localCredentials,
          remoteCredentials: const IceCredentials(
            usernameFragment: 'R',
            password: 'peer',
          ),
          responseDscp: dscp,
        ),
      );

      expect(result?.responseSend.dscp, dscp);
      expect(result?.responseSend.from, local.base);
      expect(result?.responseSend.to, remote.address);
    });
  });

  group('IceAgent.resolveDataSendPath', () {
    test('MAY send on valid pair before nomination (§12.1)', () {
      var state = preparedState();
      final nominated = CandidatePair(
        local: local,
        remote: remote,
        nominated: false,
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

      final path = IceAgent.transport.resolveDataSendPath(
        state: state,
        streamId: 's1',
        componentId: 1,
      );

      expect(path, isNotNull);
      expect(path!.source, local.base);
      expect(path.destination, remote.address);
    });
  });
}
