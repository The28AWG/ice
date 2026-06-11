import 'dart:typed_data';

import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/example_15_1_call_flow.dart';
import '../fixtures/example_15_1_gather_transport.dart';
import '../fixtures/rfc8445_examples.dart';

// RFC 8445 §15.1 — Example with IPv4 Addresses

void main() {
  group('Example15_1CallFlow trace matcher', () {
    test('canonical gathering flow has steps 1–8', () {
      final flow = Example15_1CallFlow.gatheringFlow();
      expect(flow.map((e) => e.step), [1, 2, 3, 4, 5, 6, 7, 8]);
      expect(flow.first.source?.host, Example15_1Ipv4.agentLHost);
      expect(flow[3].mappedAddress?.host, Example15_1Ipv4.natPublicHost);
    });

    test(
      'canonical connectivity flow has steps 9–21 with USE-CAND at 18–19',
      () {
        final flow = Example15_1CallFlow.connectivityFlow();
        expect(flow.first.step, 9);
        expect(flow.first.kind, CallFlowMessageKind.droppedCheck);
        expect(flow.last.step, 21);
        expect(flow.where((e) => e.useCandidate).map((e) => e.step), [18, 19]);
      },
    );

    test('full flow matches itself', () {
      final canonical = Example15_1CallFlow.fullFlow();
      expect(
        callFlowTracesMatch(expected: canonical, actual: canonical),
        isTrue,
      );
      expect(
        findFirstCallFlowMismatch(expected: canonical, actual: canonical),
        isNull,
      );
    });

    test('detects first diverging step', () {
      final expected = Example15_1CallFlow.connectivityFlow();
      final actual = List<CallFlowTraceEntry>.of(expected);
      actual[1] = CallFlowTraceEntry(
        step: 10,
        kind: CallFlowMessageKind.stunBindingRequest,
        source: Example15_1Ipv4.rPub1,
        destination: Example15_1Ipv4.rPub1,
      );

      final mismatch = findFirstCallFlowMismatch(
        expected: expected,
        actual: actual,
      );

      expect(mismatch?.index, 1);
      expect(mismatch?.reason, 'source mismatch');
    });

    test('step 9 dropped check matches isExample15_1CheckDropped', () {
      final step9 = Example15_1CallFlow.connectivityFlow().first;
      expect(step9.destination, Example15_1Ipv4.lPriv1);
      expect(isExample15_1CheckDropped(step9.destination!), isTrue);
    });
  });

  group('Example15_1Ipv4 gathering', () {
    test('L has host and srflx NAT-PUB-1 after STUN (steps 1–4)', () async {
      final result = await gatherCandidates(
        FullGatherInput(
          hostInput: const HostGatherInput(
            hosts: [Example15_1Ipv4.agentLHost],
            componentIds: [1],
          ),
          stunServers: const [Example15_1Ipv4.stunPub1],
          transport: const Example15_1GatherTransport(),
          gatherTurn: false,
          ta: Duration.zero,
        ),
      );

      final hosts = result.candidates
          .where((c) => c.type == CandidateType.host)
          .toList();
      final srflx = result.candidates
          .where((c) => c.type == CandidateType.serverReflexive)
          .toList();

      expect(hosts.single.address.host, Example15_1Ipv4.agentLHost);
      expect(srflx.single.address.host, Example15_1Ipv4.natPublicHost);
    });

    test('R srflx redundant with host (steps 6–7)', () async {
      final result = await gatherCandidates(
        FullGatherInput(
          hostInput: const HostGatherInput(
            hosts: [Example15_1Ipv4.agentRHost],
            componentIds: [1],
          ),
          stunServers: const [Example15_1Ipv4.stunPub1],
          transport: const Example15_1GatherTransport(),
          gatherTurn: false,
          ta: Duration.zero,
        ),
      );

      expect(result.candidates, hasLength(1));
      expect(result.candidates.single.type, CandidateType.host);
    });
  });

  group('Example15_1Ipv4 pairing', () {
    test('L prunes to pair L1 after redundant prune (§15.1)', () {
      final set = buildChecklistSet(
        streams: [
          ChecklistStreamInput(
            streamId: 's1',
            local: Example15_1Ipv4.localCandidatesL(),
            remote: Example15_1Ipv4.remoteCandidatesFromR(),
          ),
        ],
        localRole: IceRole.controlling,
      );

      expect(set.checklists.first.pairs, hasLength(1));
      expect(
        set.checklists.first.pairs.first.local.address.host,
        Example15_1Ipv4.agentLHost,
      );
      expect(
        set.checklists.first.pairs.first.remote.address.host,
        Example15_1Ipv4.agentRHost,
      );
    });

    test('R has pairs R1 and R2 (§15.1)', () {
      final set = buildChecklistSet(
        streams: [
          ChecklistStreamInput(
            streamId: 's1',
            local: Example15_1Ipv4.localCandidatesR(),
            remote: Example15_1Ipv4.remoteCandidatesFromL(),
          ),
        ],
        localRole: IceRole.controlled,
      );

      expect(set.checklists.first.pairs, hasLength(2));
      final remotes = <String>{};
      for (final pair in set.checklists.first.pairs) {
        remotes.add(pair.remote.address.host);
      }
      expect(
        remotes,
        containsAll([
          Example15_1Ipv4.agentLHost,
          Example15_1Ipv4.natPublicHost,
        ]),
      );
    });
  });

  group('Example15_1Ipv4 connectivity', () {
    test('step 9: R→L_PRIV check fails (address-dependent filter)', () {
      final set = buildChecklistSet(
        streams: [
          ChecklistStreamInput(
            streamId: 's1',
            local: Example15_1Ipv4.localCandidatesR(),
            remote: Example15_1Ipv4.remoteCandidatesFromL(),
          ),
        ],
        localRole: IceRole.controlled,
      );
      final initialized = initializePairStates(
        set: set,
        localRole: IceRole.controlled,
      );
      final pairR1 = initialized.checklists.first.pairs.firstWhere(
        (p) => p.remote.address.host == Example15_1Ipv4.agentLHost,
      );
      expect(isExample15_1CheckDropped(pairR1.remote.address), isTrue);

      final inProgressSet = markPairInProgress(
        set: initialized,
        streamId: 's1',
        target: pairR1,
      );
      final inProgress = inProgressSet.checklists.first.pairs.firstWhere(
        (p) => p.remote.address.host == Example15_1Ipv4.agentLHost,
      );
      final pending = PendingConnectivityCheck(
        streamId: 's1',
        pair: inProgress,
        requestSource: Example15_1Ipv4.rPub1,
        requestDestination: Example15_1Ipv4.lPriv1,
        transactionId: Uint8List.fromList(List.filled(12, 9)),
        requestPriority: 1000,
      );

      final outcome = handleBindingTimeout(
        pending: pending,
        checklistSet: inProgressSet,
        validListSet: const ValidListSet(),
      );

      expect(
        outcome.checklistSet.checklists.first.pairs
            .firstWhere(
              (p) => p.remote.address.host == Example15_1Ipv4.agentLHost,
            )
            .state,
        PairState.failed,
      );
    });

    test('steps 10–13: L check succeeds, valid pair L2 on NAT-PUB-1', () {
      final local = Example15_1Ipv4.localCandidatesL();
      final remote = Example15_1Ipv4.remoteCandidatesFromR();
      var set = buildChecklistSet(
        streams: [
          ChecklistStreamInput(streamId: 's1', local: local, remote: remote),
        ],
        localRole: IceRole.controlling,
      );
      set = initializePairStates(set: set, localRole: IceRole.controlling);
      final pairL1 = set.checklists.first.pairs.first;
      set = markPairInProgress(set: set, streamId: 's1', target: pairL1);
      final inProgress = set.checklists.first.pairs.first;

      const txId = [10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10];
      final pending = PendingConnectivityCheck(
        streamId: 's1',
        pair: inProgress,
        requestSource: Example15_1Ipv4.lPriv1,
        requestDestination: Example15_1Ipv4.rPub1,
        transactionId: Uint8List.fromList(txId),
        requestPriority: 1000,
      );

      final response = buildTestBindingSuccessResponse(
        transactionId: Uint8List.fromList(txId),
        mappedAddress: Example15_1Ipv4.natPub1,
      );

      final outcome = handleBindingResponse(
        BindingResponseContext(
          pending: pending,
          checklistSet: set,
          validListSet: const ValidListSet(),
          localCandidates: local,
          localRole: IceRole.controlling,
          responsePacket: response,
          responseSource: Example15_1Ipv4.rPub1,
          responseDestination: Example15_1Ipv4.lPriv1,
        ),
      );

      final valid = outcome.validListSet.validListFor('s1').pairs;
      expect(valid, hasLength(1));
      expect(valid.first.local.address.host, Example15_1Ipv4.natPublicHost);
      expect(valid.first.remote.address.host, Example15_1Ipv4.agentRHost);
    });

    test('steps 14–17: R triggered check adds R2 to valid list', () {
      var set = buildChecklistSet(
        streams: [
          ChecklistStreamInput(
            streamId: 's1',
            local: Example15_1Ipv4.localCandidatesR(),
            remote: Example15_1Ipv4.remoteCandidatesFromL(),
          ),
        ],
        localRole: IceRole.controlled,
      );
      set = initializePairStates(set: set, localRole: IceRole.controlled);
      final pairR2 = set.checklists.first.pairs.firstWhere(
        (p) => p.remote.address.host == Example15_1Ipv4.natPublicHost,
      );

      final queue = TriggeredCheckQueue();
      final triggered = scheduleTriggeredCheck(
        TriggeredCheckSchedule(
          checklistSet: set,
          streamId: 's1',
          pair: pairR2,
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
      final inProgress = triggeredSet.checklists.first.pairs.firstWhere(
        (p) => p.remote.address.host == Example15_1Ipv4.natPublicHost,
      );

      const txId = [14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14, 14];
      final pending = PendingConnectivityCheck(
        streamId: 's1',
        pair: inProgress,
        requestSource: Example15_1Ipv4.rPub1,
        requestDestination: Example15_1Ipv4.natPub1,
        transactionId: Uint8List.fromList(txId),
        requestPriority: 1000,
      );

      final response = buildTestBindingSuccessResponse(
        transactionId: Uint8List.fromList(txId),
        mappedAddress: Example15_1Ipv4.rPub1,
      );

      final outcome = handleBindingResponse(
        BindingResponseContext(
          pending: pending,
          checklistSet: triggeredSet,
          validListSet: const ValidListSet(),
          localCandidates: Example15_1Ipv4.localCandidatesR(),
          localRole: IceRole.controlled,
          responsePacket: response,
          responseSource: Example15_1Ipv4.natPub1,
          responseDestination: Example15_1Ipv4.rPub1,
        ),
      );

      final valid = outcome.validListSet.validListFor('s1').pairs;
      expect(valid, hasLength(1));
      expect(valid.first.local.address.host, Example15_1Ipv4.agentRHost);
      expect(valid.first.remote.address.host, Example15_1Ipv4.natPublicHost);
    });

    test('steps 18–21: L nominates L2 with USE-CANDIDATE, ICE Completed', () {
      final pairL2 = Example15_1Ipv4.pairL2();
      var validListSet = ValidListSet(
        lists: {'s1': Example15_1Ipv4.validListLAfterStep13()},
      );
      var checklistSet = ChecklistSet(
        checklists: [
          Checklist(
            streamId: 's1',
            pairs: [pairL2.copyWith(state: PairState.waiting)],
            state: ChecklistState.running,
          ),
        ],
      );
      checklistSet = markPairInProgress(
        set: checklistSet,
        streamId: 's1',
        target: pairL2,
      );
      final inProgress = checklistSet.checklists.first.pairs.first;

      const txId = [18, 18, 18, 18, 18, 18, 18, 18, 18, 18, 18, 18];
      final pending = PendingConnectivityCheck(
        streamId: 's1',
        pair: inProgress,
        requestSource: Example15_1Ipv4.natPub1,
        requestDestination: Example15_1Ipv4.rPub1,
        transactionId: Uint8List.fromList(txId),
        requestPriority: 1000,
        nominate: true,
      );

      final response = buildTestBindingSuccessResponse(
        transactionId: Uint8List.fromList(txId),
        mappedAddress: Example15_1Ipv4.natPub1,
      );

      final outcome = handleBindingResponse(
        BindingResponseContext(
          pending: pending,
          checklistSet: checklistSet,
          validListSet: validListSet,
          localCandidates: Example15_1Ipv4.localCandidatesL(),
          localRole: IceRole.controlling,
          responsePacket: response,
          responseSource: Example15_1Ipv4.rPub1,
          responseDestination: Example15_1Ipv4.natPub1,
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
