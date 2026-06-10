import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §12 — Data Handling

void main() {
  late CandidatePair validPair;
  late ValidList validList;

  setUp(() {
    validPair = CandidatePair(
      local: testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'l',
        base: TransportAddress(host: '10.0.0.1', port: 4000),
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
    validList = ValidList(pairs: [validPair]);
  });

  group('resolveSendPath', () {
    test('full agent sends from base to remote on valid pair', () {
      final path = resolveSendPath(
        DataSendContext(
          componentId: 1,
          validList: validList,
          checklistState: ChecklistState.running,
          implementation: IceImplementation.full,
          localRole: IceRole.controlling,
          iceOptions: {IceOptions.ice2},
          streamComponentIds: {1},
        ),
      );

      expect(path?.source.port, 4000);
      expect(path?.destination.host, '192.0.2.1');
      expect(path?.viaRelay, isFalse);
    });

    test('after selected pairs MUST use nominated only', () {
      final other = CandidatePair(
        local: testCandidate(
          host: '10.0.0.2',
          port: 5000,
          componentId: 1,
          priority: 100,
          foundation: 'l2',
        ),
        remote: testCandidate(
          host: '192.0.2.2',
          port: 5000,
          componentId: 1,
          priority: 100,
          foundation: 'r2',
        ),
      );
      final list = ValidList(pairs: [other, validPair]);

      final path = resolveSendPath(
        DataSendContext(
          componentId: 1,
          validList: list,
          checklistState: ChecklistState.completed,
          implementation: IceImplementation.full,
          localRole: IceRole.controlling,
          iceOptions: {IceOptions.ice2},
          streamComponentIds: {1},
        ),
      );

      expect(path?.pair.nominated, isTrue);
      expect(path?.pair.local.address.host, '10.0.0.1');
    });

    test('lite MUST NOT send until valid pair per component', () {
      expect(
        canSendForStream(
          DataSendContext(
            componentId: 1,
            validList: const ValidList(),
            checklistState: ChecklistState.running,
            implementation: IceImplementation.lite,
            localRole: IceRole.controlled,
            iceOptions: const {},
            streamComponentIds: {1},
          ),
        ),
        isFalse,
      );

      expect(
        canSendForStream(
          DataSendContext(
            componentId: 1,
            validList: validList,
            checklistState: ChecklistState.running,
            implementation: IceImplementation.lite,
            localRole: IceRole.controlled,
            iceOptions: const {},
            streamComponentIds: {1},
          ),
        ),
        isTrue,
      );
    });

    test('relayed pair defers TURN channel until ICE completes (§7.2.1)', () {
      final relayPair = CandidatePair(
        local: testCandidate(
          host: '192.0.2.10',
          port: 3478,
          componentId: 1,
          priority: 100,
          foundation: 'relay',
          type: CandidateType.relayed,
          base: const TransportAddress(host: '10.0.0.5', port: 50000),
        ),
        remote: testCandidate(
          host: '198.51.100.1',
          port: 5000,
          componentId: 1,
          priority: 200,
          foundation: 'r',
        ),
        nominated: true,
      );
      final relayList = ValidList(pairs: [relayPair]);

      final duringIce = resolveSendPath(
        DataSendContext(
          componentId: 1,
          validList: relayList,
          checklistState: ChecklistState.running,
          implementation: IceImplementation.full,
          localRole: IceRole.controlling,
          iceOptions: {IceOptions.ice2},
          streamComponentIds: {1},
        ),
      );

      expect(duringIce?.viaRelay, isTrue);
      expect(duringIce?.source.host, '10.0.0.5');
      expect(
        duringIce?.turnTransportMode,
        TurnDataTransportMode.permissionOnly,
      );

      final afterIce = resolveSendPath(
        DataSendContext(
          componentId: 1,
          validList: relayList,
          checklistState: ChecklistState.completed,
          implementation: IceImplementation.full,
          localRole: IceRole.controlling,
          iceOptions: {IceOptions.ice2},
          streamComponentIds: {1},
        ),
      );

      expect(afterIce?.turnTransportMode, TurnDataTransportMode.channel);
    });

    test('running after restart keeps previous selected pair', () {
      final previous = validPair.copyWith(nominated: false);
      final selected = resolveSelectedPairForComponent(
        SelectedPairQuery(
          validList: const ValidList(),
          componentId: 1,
          checklistState: ChecklistState.running,
          localRole: IceRole.controlling,
          iceOptions: {IceOptions.ice2},
          previousSelectedFromRestart: previous,
        ),
      );

      expect(selected, previous);
    });
  });

  group('planTurnDataTransport', () {
    test('returns null for non-relayed pair', () {
      expect(
        planTurnDataTransport(
          pair: validPair,
          checklistState: ChecklistState.completed,
        ),
        isNull,
      );
    });

    test('shouldDeferTurnChannelBind while checklist running', () {
      expect(
        shouldDeferTurnChannelBind(checklistState: ChecklistState.running),
        isTrue,
      );
      expect(
        shouldDeferTurnChannelBind(checklistState: ChecklistState.completed),
        isFalse,
      );
    });
  });

  group('shouldAcceptIncomingDatagram', () {
    test('accepts on any exchanged candidate address', () {
      final local = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'l',
      );

      expect(
        shouldAcceptIncomingDatagram(
          destination: local.address,
          localCandidates: [local],
        ),
        isTrue,
      );
      expect(
        shouldAcceptIncomingDatagram(
          destination: TransportAddress(host: '10.0.0.9', port: 1),
          localCandidates: [local],
        ),
        isFalse,
      );
    });
  });
}
