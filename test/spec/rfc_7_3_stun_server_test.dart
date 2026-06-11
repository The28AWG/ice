import 'dart:typed_data';

import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §7.3 — STUN Server Procedures

void main() {
  group('validateServerUsername', () {
    test('accepts local ufrag as first part', () {
      expect(
        validateServerUsername(
          username: 'LOCAL:REMOTE',
          localUsernameFragment: 'LOCAL',
        ),
        isTrue,
      );
    });

    test('rejects invalid format', () {
      expect(
        validateServerUsername(
          username: 'invalid',
          localUsernameFragment: 'LOCAL',
        ),
        isFalse,
      );
    });
  });

  group('parseRemoteUsernameFragment', () {
    test('returns part after colon', () {
      expect(parseRemoteUsernameFragment('LOCAL:REMOTE'), 'REMOTE');
    });
  });

  group('detectServerRoleConflict', () {
    test('controlling vs controlling: larger tiebreaker sends 487', () {
      final result = detectServerRoleConflict(
        localRole: IceRole.controlling,
        localTiebreaker: 100,
        requestRole: IceRole.controlling,
        requestTiebreaker: 50,
      );
      expect(result.sendError487, isTrue);
    });

    test(
      'controlling vs controlling: smaller tiebreaker switches to controlled',
      () {
        final result = detectServerRoleConflict(
          localRole: IceRole.controlling,
          localTiebreaker: 50,
          requestRole: IceRole.controlling,
          requestTiebreaker: 100,
        );
        expect(result.sendError487, isFalse);
        expect(result.newRole, IceRole.controlled);
      },
    );
  });

  group('handleIncomingBindingRequest', () {
    test('responds with success before peer answer', () {
      const txId = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];
      final request = buildConnectivityBindingRequest(
        ConnectivityBindingRequest(
          pair: CandidatePair(
            local: testCandidate(
              host: '10.0.0.2',
              port: 5000,
              componentId: 1,
              priority: 300,
              foundation: 'l',
            ),
            remote: testCandidate(
              host: '10.0.0.1',
              port: 5000,
              componentId: 1,
              priority: 300,
              foundation: 'r',
            ),
          ),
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

      final outcome = handleIncomingBindingRequest(
        context: IncomingBindingContext(
          packet: request,
          receivedOn: TransportAddress(host: '10.0.0.1', port: 5000),
          sourceAddress: TransportAddress(host: '10.0.0.2', port: 5000),
          mappedAddress: TransportAddress(host: '10.0.0.2', port: 5000),
          streamId: 's1',
          localRole: IceRole.controlled,
          tiebreaker: 2,
          localCredentials: const IceCredentials(
            usernameFragment: 'L',
            password: 'localpass',
          ),
        ),
        state: StunServerState(
          checklistSet: const ChecklistSet(checklists: []),
          triggeredQueues: {},
          localCandidates: [
            testCandidate(
              host: '10.0.0.1',
              port: 5000,
              componentId: 1,
              priority: 300,
              foundation: 'l',
            ),
          ],
          remoteCandidates: [],
        ),
      );

      expect(outcome, isNotNull);
      final parsed = parseStunBindingResponse(outcome!.responsePacket);
      expect(parsed.isSuccess, isTrue);
      expect(parsed.mappedAddress?.host, '10.0.0.2');
    });

    test('full implementation schedules triggered check after answer', () {
      const txId = [5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5];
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
        localRole: IceRole.controlled,
      );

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
          tiebreaker: 99,
          transactionId: Uint8List.fromList(txId),
        ),
      );

      final queues = createTriggeredQueues(['s1']);
      final outcome = handleIncomingBindingRequest(
        context: IncomingBindingContext(
          packet: request,
          receivedOn: local.base,
          sourceAddress: remote.address,
          mappedAddress: remote.address,
          streamId: 's1',
          localRole: IceRole.controlled,
          tiebreaker: 1,
          localCredentials: const IceCredentials(
            usernameFragment: 'L',
            password: 'localpass',
          ),
          remoteCredentials: const IceCredentials(
            usernameFragment: 'R',
            password: 'peerpass',
          ),
          peerAnswerReceived: true,
        ),
        state: StunServerState(
          checklistSet: set,
          triggeredQueues: queues,
          localCandidates: [local],
          remoteCandidates: [remote],
        ),
      );

      expect(outcome, isNotNull);
      expect(queues['s1']!.length, 1);
    });

    test('discards request when MESSAGE-INTEGRITY invalid after answer', () {
      const txId = [9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9];
      final request = buildConnectivityBindingRequest(
        ConnectivityBindingRequest(
          pair: CandidatePair(
            local: testCandidate(
              host: '10.0.0.2',
              port: 5000,
              componentId: 1,
              priority: 300,
              foundation: 'l',
            ),
            remote: testCandidate(
              host: '10.0.0.1',
              port: 5000,
              componentId: 1,
              priority: 300,
              foundation: 'r',
            ),
          ),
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

      final outcome = handleIncomingBindingRequest(
        context: IncomingBindingContext(
          packet: request,
          receivedOn: TransportAddress(host: '10.0.0.1', port: 5000),
          sourceAddress: TransportAddress(host: '10.0.0.2', port: 5000),
          mappedAddress: TransportAddress(host: '10.0.0.2', port: 5000),
          streamId: 's1',
          localRole: IceRole.controlled,
          tiebreaker: 2,
          localCredentials: const IceCredentials(
            usernameFragment: 'L',
            password: 'wrong-local-password',
          ),
          remoteCredentials: const IceCredentials(
            usernameFragment: 'R',
            password: 'peer',
          ),
          peerAnswerReceived: true,
        ),
        state: StunServerState(
          checklistSet: const ChecklistSet(checklists: []),
          triggeredQueues: {},
          localCandidates: [
            testCandidate(
              host: '10.0.0.1',
              port: 5000,
              componentId: 1,
              priority: 300,
              foundation: 'l',
            ),
          ],
          remoteCandidates: [],
        ),
      );

      expect(outcome, isNull);
    });

    test(
      'USE-CANDIDATE nominates valid pair when checklist pair Succeeded (§7.3.1.5)',
      () {
        const txId = [6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6];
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
        final pair = CandidatePair(
          local: local,
          remote: remote,
          state: PairState.succeeded,
        );
        final set = ChecklistSet(
          checklists: [
            Checklist(streamId: 's1', pairs: [pair]),
          ],
        );
        final validListSet = ValidListSet(
          lists: {
            's1': ValidList(pairs: [pair]),
          },
        );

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
            tiebreaker: 99,
            nominate: true,
            transactionId: Uint8List.fromList(txId),
          ),
        );

        final queues = createTriggeredQueues(['s1']);
        final outcome = handleIncomingBindingRequest(
          context: IncomingBindingContext(
            packet: request,
            receivedOn: local.base,
            sourceAddress: remote.address,
            mappedAddress: remote.address,
            streamId: 's1',
            localRole: IceRole.controlled,
            tiebreaker: 1,
            localCredentials: const IceCredentials(
              usernameFragment: 'L',
              password: 'localpass',
            ),
            remoteCredentials: const IceCredentials(
              usernameFragment: 'R',
              password: 'peerpass',
            ),
            peerAnswerReceived: true,
          ),
          state: StunServerState(
            checklistSet: set,
            triggeredQueues: queues,
            localCandidates: [local],
            remoteCandidates: [remote],
            validListSet: validListSet,
          ),
        );

        expect(outcome, isNotNull);
        expect(queues['s1']!.isEmpty, isTrue);
        final valid = outcome!.state.validListSet.validListFor('s1');
        expect(valid.pairs.single.nominated, isTrue);
        expect(
          outcome.state.checklistSet.checklists.single.state,
          ChecklistState.completed,
        );
      },
    );

    test('USE-CANDIDATE enqueues pending controlled nomination (§7.3.1.5)', () {
      const txId = [7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7];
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
        localRole: IceRole.controlled,
      );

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
          tiebreaker: 99,
          nominate: true,
          transactionId: Uint8List.fromList(txId),
        ),
      );

      final queues = createTriggeredQueues(['s1']);
      final outcome = handleIncomingBindingRequest(
        context: IncomingBindingContext(
          packet: request,
          receivedOn: local.base,
          sourceAddress: remote.address,
          mappedAddress: remote.address,
          streamId: 's1',
          localRole: IceRole.controlled,
          tiebreaker: 1,
          localCredentials: const IceCredentials(
            usernameFragment: 'L',
            password: 'localpass',
          ),
          remoteCredentials: const IceCredentials(
            usernameFragment: 'R',
            password: 'peerpass',
          ),
          peerAnswerReceived: true,
        ),
        state: StunServerState(
          checklistSet: set,
          triggeredQueues: queues,
          localCandidates: [local],
          remoteCandidates: [remote],
        ),
      );

      expect(outcome?.pendingNomination, isTrue);
      expect(queues['s1']!.popEntry()?.pendingControlledNomination, isTrue);
    });

    test('rejects USE-CANDIDATE when acceptNomination is false (§7.3.1.5)', () {
      const txId = [8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8];
      final request = buildConnectivityBindingRequest(
        ConnectivityBindingRequest(
          pair: CandidatePair(
            local: testCandidate(
              host: '10.0.0.2',
              port: 5000,
              componentId: 1,
              priority: 300,
              foundation: 'l',
            ),
            remote: testCandidate(
              host: '10.0.0.1',
              port: 5000,
              componentId: 1,
              priority: 300,
              foundation: 'r',
            ),
          ),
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
          nominate: true,
          transactionId: Uint8List.fromList(txId),
        ),
      );

      final outcome = handleIncomingBindingRequest(
        context: IncomingBindingContext(
          packet: request,
          receivedOn: TransportAddress(host: '10.0.0.1', port: 5000),
          sourceAddress: TransportAddress(host: '10.0.0.2', port: 5000),
          mappedAddress: TransportAddress(host: '10.0.0.2', port: 5000),
          streamId: 's1',
          localRole: IceRole.controlled,
          tiebreaker: 2,
          localCredentials: const IceCredentials(
            usernameFragment: 'L',
            password: 'localpass',
          ),
          acceptNomination: false,
          peerAnswerReceived: true,
        ),
        state: StunServerState(
          checklistSet: const ChecklistSet(checklists: []),
          triggeredQueues: {},
          localCandidates: [
            testCandidate(
              host: '10.0.0.1',
              port: 5000,
              componentId: 1,
              priority: 300,
              foundation: 'l',
            ),
          ],
          remoteCandidates: [],
        ),
      );

      expect(outcome?.rejectNomination, isTrue);
      final parsed = parseStunBindingResponse(outcome!.responsePacket);
      expect(parsed.isSuccess, isFalse);
      expect(parsed.errorCode, 400);
    });
  });

  group('verifyIncomingBindingRequestAuth', () {
    test('accepts valid connectivity Binding request (§7.3)', () {
      const txId = [2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2];
      final packet = buildConnectivityBindingRequest(
        ConnectivityBindingRequest(
          pair: CandidatePair(
            local: testCandidate(
              host: '10.0.0.2',
              port: 5000,
              componentId: 1,
              priority: 300,
              foundation: 'l',
            ),
            remote: testCandidate(
              host: '10.0.0.1',
              port: 5000,
              componentId: 1,
              priority: 300,
              foundation: 'r',
            ),
          ),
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

      expect(
        verifyIncomingBindingRequestAuth(
          packet: packet,
          localPassword: 'localpass',
        ),
        isTrue,
      );
    });

    test('rejects tampered packet', () {
      const txId = [3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3];
      final packet = buildConnectivityBindingRequest(
        ConnectivityBindingRequest(
          pair: CandidatePair(
            local: testCandidate(
              host: '10.0.0.2',
              port: 5000,
              componentId: 1,
              priority: 300,
              foundation: 'l',
            ),
            remote: testCandidate(
              host: '10.0.0.1',
              port: 5000,
              componentId: 1,
              priority: 300,
              foundation: 'r',
            ),
          ),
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
      packet[packet.length - 1] ^= 0xFF;

      expect(
        verifyIncomingBindingRequestAuth(
          packet: packet,
          localPassword: 'localpass',
        ),
        isFalse,
      );
    });
  });
}
