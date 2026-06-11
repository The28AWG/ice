import 'dart:typed_data';

import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/example_15_2_gather_transport.dart';
import '../fixtures/example_15_2_ipv6.dart';

// RFC 8445 §15.2 — Example with IPv6 Addresses

void main() {
  group('Example15_2Ipv6 gathering', () {
    test('L host only after srflx redundant (steps 1–2)', () async {
      final result = await gatherCandidates(
        FullGatherInput(
          hostInput: const HostGatherInput(
            hosts: [Example15_2Ipv6.agentLHost],
            componentIds: [1],
          ),
          stunServers: const [Example15_2Ipv6.stunPub1],
          transport: const Example15_2GatherTransport(),
          gatherTurn: false,
          ta: Duration.zero,
        ),
      );

      expect(result.candidates, hasLength(1));
      expect(result.candidates.single.address.host, Example15_2Ipv6.agentLHost);
      expect(result.candidates.single.type, CandidateType.host);
    });

    test('R host only after srflx redundant (steps 4–5)', () async {
      final result = await gatherCandidates(
        FullGatherInput(
          hostInput: const HostGatherInput(
            hosts: [Example15_2Ipv6.agentRHost],
            componentIds: [1],
          ),
          stunServers: const [Example15_2Ipv6.stunPub1],
          transport: const Example15_2GatherTransport(),
          gatherTurn: false,
          ta: Duration.zero,
        ),
      );

      expect(result.candidates, hasLength(1));
      expect(result.candidates.single.type, CandidateType.host);
    });
  });

  group('Example15_2Ipv6 pairing', () {
    test('single pair L1 at L and R1 at R (§15.2)', () {
      final setL = buildChecklistSet(
        streams: [
          ChecklistStreamInput(
            streamId: 's1',
            local: Example15_2Ipv6.localCandidatesL(),
            remote: Example15_2Ipv6.remoteCandidatesFromR(),
          ),
        ],
        localRole: IceRole.controlling,
      );
      final setR = buildChecklistSet(
        streams: [
          ChecklistStreamInput(
            streamId: 's1',
            local: Example15_2Ipv6.localCandidatesR(),
            remote: Example15_2Ipv6.remoteCandidatesFromL(),
          ),
        ],
        localRole: IceRole.controlled,
      );

      expect(setL.checklists.first.pairs, hasLength(1));
      expect(setR.checklists.first.pairs, hasLength(1));
      expect(
        setL.checklists.first.pairs.first.local.address.host,
        Example15_2Ipv6.agentLHost,
      );
      expect(
        setL.checklists.first.pairs.first.remote.address.host,
        Example15_2Ipv6.agentRHost,
      );
    });
  });

  group('Example15_2Ipv6 connectivity', () {
    test('steps 7–8: L check succeeds, L1 on valid list', () {
      final local = Example15_2Ipv6.localCandidatesL();
      final remote = Example15_2Ipv6.remoteCandidatesFromR();
      var set = buildChecklistSet(
        streams: [
          ChecklistStreamInput(streamId: 's1', local: local, remote: remote),
        ],
        localRole: IceRole.controlling,
      );
      set = initializePairStates(set: set, localRole: IceRole.controlling);
      final pairL1 = set.checklists.first.pairs.first;
      set = markPairInProgress(set: set, streamId: 's1', target: pairL1);

      const txId = [7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7];
      final pending = PendingConnectivityCheck(
        streamId: 's1',
        pair: set.checklists.first.pairs.first,
        requestSource: Example15_2Ipv6.lPub1,
        requestDestination: Example15_2Ipv6.rPub1,
        transactionId: Uint8List.fromList(txId),
        requestPriority: 1000,
      );

      final response = buildTestBindingSuccessResponse(
        transactionId: Uint8List.fromList(txId),
        mappedAddress: Example15_2Ipv6.lPub1,
      );

      final outcome = handleBindingResponse(
        BindingResponseContext(
          pending: pending,
          checklistSet: set,
          validListSet: const ValidListSet(),
          localCandidates: local,
          localRole: IceRole.controlling,
          responsePacket: response,
          responseSource: Example15_2Ipv6.rPub1,
          responseDestination: Example15_2Ipv6.lPub1,
        ),
      );

      final valid = outcome.validListSet.validListFor('s1').pairs;
      expect(valid, hasLength(1));
      expect(valid.first.local.address.host, Example15_2Ipv6.agentLHost);
      expect(valid.first.remote.address.host, Example15_2Ipv6.agentRHost);
    });

    test('steps 9–10: R triggered check adds R1 to valid list', () {
      var set = buildChecklistSet(
        streams: [
          ChecklistStreamInput(
            streamId: 's1',
            local: Example15_2Ipv6.localCandidatesR(),
            remote: Example15_2Ipv6.remoteCandidatesFromL(),
          ),
        ],
        localRole: IceRole.controlled,
      );
      set = initializePairStates(set: set, localRole: IceRole.controlled);
      final pairR1 = set.checklists.first.pairs.first;

      final queue = TriggeredCheckQueue();
      final triggered = scheduleTriggeredCheck(
        TriggeredCheckSchedule(
          checklistSet: set,
          streamId: 's1',
          pair: pairR1,
          localRole: IceRole.controlled,
          queue: queue,
        ),
      );
      final entry = queue.popEntry();
      expect(entry, isNotNull);

      var triggeredSet = markPairInProgress(
        set: triggered.checklistSet,
        streamId: 's1',
        target: entry!.pair,
      );

      const txId = [9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9];
      final pending = PendingConnectivityCheck(
        streamId: 's1',
        pair: triggeredSet.checklists.first.pairs.first,
        requestSource: Example15_2Ipv6.rPub1,
        requestDestination: Example15_2Ipv6.lPub1,
        transactionId: Uint8List.fromList(txId),
        requestPriority: 1000,
      );

      final response = buildTestBindingSuccessResponse(
        transactionId: Uint8List.fromList(txId),
        mappedAddress: Example15_2Ipv6.rPub1,
      );

      final outcome = handleBindingResponse(
        BindingResponseContext(
          pending: pending,
          checklistSet: triggeredSet,
          validListSet: const ValidListSet(),
          localCandidates: Example15_2Ipv6.localCandidatesR(),
          localRole: IceRole.controlled,
          responsePacket: response,
          responseSource: Example15_2Ipv6.lPub1,
          responseDestination: Example15_2Ipv6.rPub1,
        ),
      );

      final valid = outcome.validListSet.validListFor('s1').pairs;
      expect(valid, hasLength(1));
      expect(valid.first.local.address.host, Example15_2Ipv6.agentRHost);
      expect(valid.first.remote.address.host, Example15_2Ipv6.agentLHost);
    });

    test('steps 11–12: L nominates L1, ICE Completed', () {
      final pairL1 = Example15_2Ipv6.pairL1();
      var validListSet = ValidListSet(
        lists: {'s1': Example15_2Ipv6.validListLAfterStep8()},
      );
      var checklistSet = ChecklistSet(
        checklists: [
          Checklist(
            streamId: 's1',
            pairs: [pairL1.copyWith(state: PairState.waiting)],
            state: ChecklistState.running,
          ),
        ],
      );
      checklistSet = markPairInProgress(
        set: checklistSet,
        streamId: 's1',
        target: pairL1,
      );

      const txId = [11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11];
      final pending = PendingConnectivityCheck(
        streamId: 's1',
        pair: checklistSet.checklists.first.pairs.first,
        requestSource: Example15_2Ipv6.lPub1,
        requestDestination: Example15_2Ipv6.rPub1,
        transactionId: Uint8List.fromList(txId),
        requestPriority: 1000,
        nominate: true,
      );

      final response = buildTestBindingSuccessResponse(
        transactionId: Uint8List.fromList(txId),
        mappedAddress: Example15_2Ipv6.lPub1,
      );

      final outcome = handleBindingResponse(
        BindingResponseContext(
          pending: pending,
          checklistSet: checklistSet,
          validListSet: validListSet,
          localCandidates: Example15_2Ipv6.localCandidatesL(),
          localRole: IceRole.controlling,
          responsePacket: response,
          responseSource: Example15_2Ipv6.rPub1,
          responseDestination: Example15_2Ipv6.lPub1,
        ),
      );

      expect(
        outcome.validListSet.validListFor('s1').pairs.first.nominated,
        isTrue,
      );

      final concluded = concludeChecklistSet(
        checklistSet: outcome.checklistSet,
        validListSet: outcome.validListSet,
      );
      expect(concluded.checklists.first.state, ChecklistState.completed);
      expect(computeIceSessionState(concluded), IceSessionState.completed);
    });
  });
}
