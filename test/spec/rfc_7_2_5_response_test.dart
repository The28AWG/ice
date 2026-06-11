import 'dart:typed_data';

import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 Â§7.2.5 â Processing the Response

void main() {
  group('isSymmetricTransportAddresses', () {
    test('symmetric when response mirrors request', () {
      final source = TransportAddress(host: '10.0.0.1', port: 5000);
      final dest = TransportAddress(host: '192.0.2.1', port: 5000);
      expect(
        isSymmetricTransportAddresses(
          requestSource: source,
          requestDestination: dest,
          responseSource: dest,
          responseDestination: source,
        ),
        isTrue,
      );
    });

    test('non-symmetric when ports differ', () {
      final source = TransportAddress(host: '10.0.0.1', port: 5000);
      final dest = TransportAddress(host: '192.0.2.1', port: 5000);
      final wrong = TransportAddress(host: '192.0.2.1', port: 5001);
      expect(
        isSymmetricTransportAddresses(
          requestSource: source,
          requestDestination: dest,
          responseSource: wrong,
          responseDestination: source,
        ),
        isFalse,
      );
    });
  });

  group('handleBindingResponse', () {
    late ChecklistSet checklistSet;
    late PendingConnectivityCheck pending;
    const txId = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];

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
      checklistSet = initializePairStates(
        set: set,
        localRole: IceRole.controlling,
      );
      final pair = checklistSet.checklists.first.pairs.first.copyWith(
        state: PairState.inProgress,
      );
      checklistSet = ChecklistSet(
        checklists: [
          checklistSet.checklists.first.copyWith(pairs: [pair]),
        ],
      );
      pending = PendingConnectivityCheck(
        streamId: 's1',
        pair: pair,
        requestSource: local.base,
        requestDestination: remote.address,
        transactionId: Uint8List.fromList(txId),
        requestPriority: 1000,
      );
    });

    test('success marks pair Succeeded and adds to valid list', () {
      final response = buildTestBindingSuccessResponse(
        transactionId: Uint8List.fromList(txId),
        mappedAddress: TransportAddress(host: '10.0.0.1', port: 5000),
      );

      final outcome = handleBindingResponse(
        BindingResponseContext(
          pending: pending,
          checklistSet: checklistSet,
          validListSet: const ValidListSet(),
          localCandidates: [pending.pair.local],
          localRole: IceRole.controlling,
          responsePacket: response,
          responseSource: pending.requestDestination,
          responseDestination: pending.requestSource,
        ),
      );

      expect(
        outcome.checklistSet.checklists.first.pairs.first.state,
        PairState.succeeded,
      );
      expect(outcome.validListSet.validListFor('s1').pairs, isNotEmpty);
    });

    test('non-symmetric response sets pair Failed', () {
      final response = buildTestBindingSuccessResponse(
        transactionId: Uint8List.fromList(txId),
        mappedAddress: TransportAddress(host: '10.0.0.1', port: 5000),
      );

      final outcome = handleBindingResponse(
        BindingResponseContext(
          pending: pending,
          checklistSet: checklistSet,
          validListSet: const ValidListSet(),
          localCandidates: [pending.pair.local],
          localRole: IceRole.controlling,
          responsePacket: response,
          responseSource: TransportAddress(host: '192.0.2.1', port: 5001),
          responseDestination: pending.requestSource,
        ),
      );

      expect(
        outcome.checklistSet.checklists.first.pairs.first.state,
        PairState.failed,
      );
    });

    test('timeout sets pair Failed', () {
      final outcome = handleBindingTimeout(
        pending: pending,
        checklistSet: checklistSet,
        validListSet: const ValidListSet(),
      );

      expect(
        outcome.checklistSet.checklists.first.pairs.first.state,
        PairState.failed,
      );
    });

    test('rejects response with invalid MESSAGE-INTEGRITY (§7.2.5.2.4)', () {
      final response = buildBindingSuccessResponse(
        BindingSuccessResponse(
          transactionId: Uint8List.fromList(txId),
          mappedAddress: TransportAddress(host: '10.0.0.1', port: 5000),
          password: 'localpass',
        ),
      );

      final outcome = handleBindingResponse(
        BindingResponseContext(
          pending: pending,
          checklistSet: checklistSet,
          validListSet: const ValidListSet(),
          localCandidates: [pending.pair.local],
          localRole: IceRole.controlling,
          responsePacket: response,
          responseSource: pending.requestDestination,
          responseDestination: pending.requestSource,
          remotePassword: 'wrong-password',
        ),
      );

      expect(
        outcome.checklistSet.checklists.first.pairs.first.state,
        PairState.failed,
      );
    });

    test('accepts signed response when remotePassword matches (§7.2.2)', () {
      const password = 'peer-remote-pass';
      final response = buildBindingSuccessResponse(
        BindingSuccessResponse(
          transactionId: Uint8List.fromList(txId),
          mappedAddress: TransportAddress(host: '10.0.0.1', port: 5000),
          password: password,
        ),
      );

      final outcome = handleBindingResponse(
        BindingResponseContext(
          pending: pending,
          checklistSet: checklistSet,
          validListSet: const ValidListSet(),
          localCandidates: [pending.pair.local],
          localRole: IceRole.controlling,
          responsePacket: response,
          responseSource: pending.requestDestination,
          responseDestination: pending.requestSource,
          remotePassword: password,
        ),
      );

      expect(
        outcome.checklistSet.checklists.first.pairs.first.state,
        PairState.succeeded,
      );
    });

    test('triggered USE-CANDIDATE failure fails checklist (§7.3.1.5)', () {
      final validPair = pending.pair;
      final validListSet = ValidListSet(
        lists: {
          's1': ValidList(pairs: [validPair]),
        },
      );
      final nominationPending = PendingConnectivityCheck(
        streamId: pending.streamId,
        pair: pending.pair,
        requestSource: pending.requestSource,
        requestDestination: pending.requestDestination,
        transactionId: pending.transactionId,
        requestPriority: pending.requestPriority,
        triggeredByUseCandidate: true,
      );

      final outcome = handleBindingTimeout(
        pending: nominationPending,
        checklistSet: checklistSet,
        validListSet: validListSet,
      );

      expect(
        outcome.checklistSet.checklists.first.state,
        ChecklistState.failed,
      );
      expect(outcome.validListSet.validListFor('s1').pairs, isEmpty);
    });

    test('ignores response with mismatched transaction ID (§7.2.5 R1)', () {
      final response = buildTestBindingSuccessResponse(
        transactionId: Uint8List.fromList(List.filled(12, 99)),
        mappedAddress: TransportAddress(host: '10.0.0.1', port: 5000),
      );

      final outcome = handleBindingResponse(
        BindingResponseContext(
          pending: pending,
          checklistSet: checklistSet,
          validListSet: const ValidListSet(),
          localCandidates: [pending.pair.local],
          localRole: IceRole.controlling,
          responsePacket: response,
          responseSource: pending.requestDestination,
          responseDestination: pending.requestSource,
        ),
      );

      expect(
        outcome.checklistSet.checklists.first.pairs.first.state,
        PairState.inProgress,
      );
    });

    test('keeps valid list separate from checklist (§7.2.5.3.2)', () {
      final response = buildTestBindingSuccessResponse(
        transactionId: Uint8List.fromList(txId),
        mappedAddress: TransportAddress(host: '10.0.0.1', port: 5000),
      );

      final outcome = handleBindingResponse(
        BindingResponseContext(
          pending: pending,
          checklistSet: checklistSet,
          validListSet: const ValidListSet(),
          localCandidates: [pending.pair.local],
          localRole: IceRole.controlling,
          responsePacket: response,
          responseSource: pending.requestDestination,
          responseDestination: pending.requestSource,
        ),
      );

      final checklistPair = outcome.checklistSet.checklists.first.pairs.first;
      final validPair = outcome.validListSet.validListFor('s1').pairs.first;

      expect(checklistPair.state, PairState.succeeded);
      expect(validPair.state, PairState.frozen);
      expect(
        outcome.validListSet.validListFor('s1').pairs,
        isNot(same(checklistSet.checklists.first.pairs)),
      );
    });

    test('nominated flag only on valid list pair (§7.2.5.3.4)', () {
      final nominationPending = PendingConnectivityCheck(
        streamId: pending.streamId,
        pair: pending.pair,
        requestSource: pending.requestSource,
        requestDestination: pending.requestDestination,
        transactionId: pending.transactionId,
        requestPriority: pending.requestPriority,
        nominate: true,
      );
      final response = buildTestBindingSuccessResponse(
        transactionId: Uint8List.fromList(txId),
        mappedAddress: TransportAddress(host: '10.0.0.1', port: 5000),
      );

      final outcome = handleBindingResponse(
        BindingResponseContext(
          pending: nominationPending,
          checklistSet: checklistSet,
          validListSet: const ValidListSet(),
          localCandidates: [pending.pair.local],
          localRole: IceRole.controlling,
          responsePacket: response,
          responseSource: pending.requestDestination,
          responseDestination: pending.requestSource,
        ),
      );

      final checklistPair = outcome.checklistSet.checklists.first.pairs.first;
      final validPair = outcome.validListSet.validListFor('s1').pairs.first;

      expect(checklistPair.nominated, isFalse);
      expect(validPair.nominated, isTrue);
      expect(outcome.nominatedComponent, isNotNull);
    });

    test('unfreezes Frozen pairs with same foundation across checklist set '
        '(§7.2.5.3.3)', () {
      final localAudio = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'shared',
      );
      final localVideo = testCandidate(
        host: '10.0.0.2',
        port: 5000,
        componentId: 1,
        priority: 200,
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
        priority: 300,
        foundation: 'r',
      );
      final set = buildChecklistSet(
        streams: [
          ChecklistStreamInput(
            streamId: 'audio',
            local: [localAudio],
            remote: [remote],
          ),
          ChecklistStreamInput(
            streamId: 'video',
            local: [localVideo],
            remote: [remoteVideo],
          ),
        ],
        localRole: IceRole.controlling,
      );
      var multiSet = initializePairStates(
        set: set,
        localRole: IceRole.controlling,
      );
      final audioPair = multiSet.checklists.first.pairs.first.copyWith(
        state: PairState.inProgress,
      );
      final videoPair = multiSet.checklists[1].pairs.first;
      expect(videoPair.state, PairState.frozen);
      expect(
        computePairFoundation(audioPair),
        computePairFoundation(videoPair),
      );
      multiSet = ChecklistSet(
        checklists: [
          multiSet.checklists.first.copyWith(pairs: [audioPair]),
          multiSet.checklists[1],
        ],
      );
      final multiPending = PendingConnectivityCheck(
        streamId: 'audio',
        pair: audioPair,
        requestSource: localAudio.base,
        requestDestination: remote.address,
        transactionId: Uint8List.fromList(txId),
        requestPriority: 1000,
      );
      final response = buildTestBindingSuccessResponse(
        transactionId: Uint8List.fromList(txId),
        mappedAddress: TransportAddress(host: '10.0.0.1', port: 5000),
      );

      final outcome = handleBindingResponse(
        BindingResponseContext(
          pending: multiPending,
          checklistSet: multiSet,
          validListSet: const ValidListSet(),
          localCandidates: [localAudio, localVideo],
          localRole: IceRole.controlling,
          responsePacket: response,
          responseSource: multiPending.requestDestination,
          responseDestination: multiPending.requestSource,
        ),
      );

      expect(
        outcome.checklistSet.checklists[1].pairs.first.state,
        PairState.waiting,
      );
    });

    test(
      'failure does not change other pairs with same foundation (§7.2.5.2)',
      () {
        final localHigh = testCandidate(
          host: '10.0.0.1',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'shared',
        );
        final localLow = testCandidate(
          host: '10.0.0.2',
          port: 5000,
          componentId: 1,
          priority: 200,
          foundation: 'shared',
        );
        final remote = testCandidate(
          host: '192.0.2.1',
          port: 5000,
          componentId: 1,
          priority: 300,
          foundation: 'r',
        );
        final remoteAlt = testCandidate(
          host: '192.0.2.2',
          port: 5000,
          componentId: 1,
          priority: 250,
          foundation: 'r',
        );
        final set = buildChecklistSet(
          streams: [
            ChecklistStreamInput(
              streamId: 's1',
              local: [localHigh, localLow],
              remote: [remote, remoteAlt],
            ),
          ],
          localRole: IceRole.controlling,
        );
        var failureSet = initializePairStates(
          set: set,
          localRole: IceRole.controlling,
        );
        final inProgress = failureSet.checklists.first.pairs.first.copyWith(
          state: PairState.inProgress,
        );
        final frozenSibling = failureSet.checklists.first.pairs[1];
        expect(frozenSibling.state, PairState.frozen);
        expect(
          computePairFoundation(inProgress),
          computePairFoundation(frozenSibling),
        );
        failureSet = ChecklistSet(
          checklists: [
            failureSet.checklists.first.copyWith(
              pairs: [inProgress, frozenSibling],
            ),
          ],
        );
        final failurePending = PendingConnectivityCheck(
          streamId: 's1',
          pair: inProgress,
          requestSource: localHigh.base,
          requestDestination: remote.address,
          transactionId: Uint8List.fromList(txId),
          requestPriority: 1000,
        );

        final outcome = handleBindingTimeout(
          pending: failurePending,
          checklistSet: failureSet,
          validListSet: const ValidListSet(),
        );

        expect(
          outcome.checklistSet.checklists.first.pairs.first.state,
          PairState.failed,
        );
        expect(
          outcome.checklistSet.checklists.first.pairs[1].state,
          PairState.frozen,
        );
      },
    );

    test('487 delegates to role conflict handler without failing pair '
        '(§7.2.5.1)', () {
      final response = buildBindingErrorResponse(
        BindingErrorResponse(
          transactionId: Uint8List.fromList(txId),
          errorCode: StunErrorCode.roleConflict,
          password: 'pass',
        ),
      );

      final outcome = handleBindingResponse(
        BindingResponseContext(
          pending: pending,
          checklistSet: checklistSet,
          validListSet: const ValidListSet(),
          localCandidates: [pending.pair.local],
          localRole: IceRole.controlling,
          responsePacket: response,
          responseSource: pending.requestDestination,
          responseDestination: pending.requestSource,
        ),
      );

      expect(outcome.roleConflict, isNotNull);
      expect(outcome.triggeredPair, isNotNull);
      expect(
        outcome.checklistSet.checklists.first.pairs.first.state,
        PairState.waiting,
      );
    });

    test('discovers peer-reflexive when mapped differs', () {
      final response = buildTestBindingSuccessResponse(
        transactionId: Uint8List.fromList(txId),
        mappedAddress: TransportAddress(host: '203.0.113.5', port: 5000),
      );

      final outcome = handleBindingResponse(
        BindingResponseContext(
          pending: pending,
          checklistSet: checklistSet,
          validListSet: const ValidListSet(),
          localCandidates: [pending.pair.local],
          localRole: IceRole.controlling,
          responsePacket: response,
          responseSource: pending.requestDestination,
          responseDestination: pending.requestSource,
        ),
      );

      expect(outcome.newLocalCandidates, hasLength(1));
      expect(
        outcome.newLocalCandidates.first.type,
        CandidateType.peerReflexive,
      );
    });
  });

  group('correlateBindingResponse', () {
    test('finds pending check by transaction ID (§7.2.5 R1)', () {
      const txId = [2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2];
      final pending = PendingConnectivityCheck(
        streamId: 's1',
        pair: CandidatePair(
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
        ),
        requestSource: TransportAddress(host: '10.0.0.1', port: 5000),
        requestDestination: TransportAddress(host: '192.0.2.1', port: 5000),
        transactionId: Uint8List.fromList(txId),
        requestPriority: 1000,
      );
      final response = buildTestBindingSuccessResponse(
        transactionId: Uint8List.fromList(txId),
        mappedAddress: TransportAddress(host: '10.0.0.1', port: 5000),
      );

      final correlated = correlateBindingResponse(
        BindingCorrelationRequest(
          pendingChecks: [pending],
          responsePacket: response,
          responseSource: pending.requestDestination,
          responseDestination: pending.requestSource,
        ),
      );

      expect(correlated?.pending, pending);
    });
  });

  group('handleBindingIcmpFailure', () {
    late ChecklistSet checklistSet;
    late PendingConnectivityCheck pending;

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
      checklistSet = initializePairStates(
        set: set,
        localRole: IceRole.controlling,
      );
      final pair = checklistSet.checklists.first.pairs.first.copyWith(
        state: PairState.inProgress,
      );
      checklistSet = ChecklistSet(
        checklists: [
          checklistSet.checklists.first.copyWith(pairs: [pair]),
        ],
      );
      pending = PendingConnectivityCheck(
        streamId: 's1',
        pair: pair,
        requestSource: local.base,
        requestDestination: remote.address,
        transactionId: Uint8List(12),
        requestPriority: 1000,
      );
    });

    test(
      'hard ICMP sets pair Failed when embedded UDP matches (§7.2.5.2.2)',
      () {
        final outcome = handleBindingIcmpFailure(
          BindingIcmpFailureContext(
            pending: pending,
            checklistSet: checklistSet,
            validListSet: const ValidListSet(),
            icmp: ConnectivityIcmpError(
              type: 3,
              code: 3,
              payloadAfterHeader: _embeddedUdpPayload(
                source: pending.requestSource,
                destination: pending.requestDestination,
              ),
            ),
          ),
        );

        expect(
          outcome.checklistSet.checklists.first.pairs.first.state,
          PairState.failed,
        );
      },
    );

    test('ignores ICMP when embedded UDP does not match', () {
      final outcome = handleBindingIcmpFailure(
        BindingIcmpFailureContext(
          pending: pending,
          checklistSet: checklistSet,
          validListSet: const ValidListSet(),
          icmp: ConnectivityIcmpError(
            type: 3,
            code: 3,
            payloadAfterHeader: _embeddedUdpPayload(
              source: TransportAddress(host: '1.2.3.4', port: 9999),
              destination: TransportAddress(host: '5.6.7.8', port: 8888),
            ),
          ),
        ),
      );

      expect(
        outcome.checklistSet.checklists.first.pairs.first.state,
        PairState.inProgress,
      );
    });

    test('ignores ICMP when processing disabled', () {
      final outcome = handleBindingIcmpFailure(
        BindingIcmpFailureContext(
          pending: pending,
          checklistSet: checklistSet,
          validListSet: const ValidListSet(),
          icmp: ConnectivityIcmpError(
            type: 3,
            code: 3,
            payloadAfterHeader: _embeddedUdpPayload(
              source: pending.requestSource,
              destination: pending.requestDestination,
            ),
          ),
          processIcmpErrors: false,
        ),
      );

      expect(
        outcome.checklistSet.checklists.first.pairs.first.state,
        PairState.inProgress,
      );
    });
  });
}

Uint8List _embeddedUdpPayload({
  required TransportAddress source,
  required TransportAddress destination,
}) {
  final payload = Uint8List(28);
  payload[0] = 0x45;
  _writeIpv4(payload, 12, source.host);
  _writeIpv4(payload, 16, destination.host);
  payload[20] = source.port >> 8;
  payload[21] = source.port & 0xFF;
  payload[22] = destination.port >> 8;
  payload[23] = destination.port & 0xFF;
  return payload;
}

void _writeIpv4(Uint8List data, int offset, String host) {
  final parts = host.split('.');
  for (var i = 0; i < 4; i++) {
    data[offset + i] = int.parse(parts[i]);
  }
}
