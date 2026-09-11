import 'dart:typed_data';

import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §11 — Keepalives

void main() {
  late CandidatePair pair;

  setUp(() {
    pair = CandidatePair(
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
    );
  });

  group('KeepaliveConfig', () {
    test('default Tr is 15 seconds', () {
      expect(KeepaliveConfig.defaultTr, const Duration(seconds: 15));
    });

    test('enforces minimum Tr of 15 seconds', () {
      const config = KeepaliveConfig(tr: Duration(seconds: 5));
      expect(config.resolvedTr(), const Duration(seconds: 15));
    });
  });

  group('buildBindingIndication', () {
    test('is indication without MESSAGE-INTEGRITY', () {
      const txId = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];
      final packet = buildBindingIndication(
        transactionId: Uint8List.fromList(txId),
      );

      expect(isBindingIndication(packet), isTrue);
      final attrs = decodeStunAttributes(packet);
      expect(attrs.containsKey(StunAttributeType.messageIntegrity), isFalse);
      expect(attrs.containsKey(StunAttributeType.fingerprint), isTrue);
      expect(attrs.containsKey(StunAttributeType.username), isFalse);
    });
  });

  group('buildKeepaliveForPair', () {
    test('uses local base and remote address', () {
      final path = buildKeepaliveForPair(pair);
      expect(path.source.port, 4000);
      expect(path.destination.host, '192.0.2.1');
      expect(isBindingIndication(path.packet), isTrue);
    });
  });

  group('KeepaliveManager', () {
    test('sends keepalive when Tr elapsed', () {
      final manager = KeepaliveManager();
      final t0 = DateTime(2020, 1, 1, 12, 0, 0);
      manager.onPacketSent(pair, t0);

      final due = manager.collectDueKeepalives(
        candidatePairs: [pair],
        now: t0.add(const Duration(seconds: 16)),
      );

      expect(due, hasLength(1));
    });

    test('no keepalive before Tr elapsed', () {
      final manager = KeepaliveManager();
      final t0 = DateTime(2020, 1, 1, 12, 0, 0);
      manager.onPacketSent(pair, t0);

      final due = manager.collectDueKeepalives(
        candidatePairs: [pair],
        now: t0.add(const Duration(seconds: 10)),
      );

      expect(due, isEmpty);
    });

    test('uses selected pairs only when set', () {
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
      final manager = KeepaliveManager()..updateSelectedPairs([pair]);

      final due = manager.collectDueKeepalives(
        candidatePairs: [pair, other],
        now: DateTime(2020, 1, 1),
      );

      expect(due, hasLength(1));
      expect(due.first.pair.local.address.host, '10.0.0.1');
    });

    test('stops on session terminate', () {
      final manager = KeepaliveManager()
        ..setSessionState(IceSessionState.failed);

      final due = manager.collectDueKeepalives(
        candidatePairs: [pair],
        now: DateTime(2020, 1, 1),
      );

      expect(due, isEmpty);
    });
  });

  group('runKeepaliveTick', () {
    test('marks pairs sent and returns due paths', () {
      final manager = KeepaliveManager();
      final t0 = DateTime(2020, 1, 1, 12, 0, 0);

      final result = runKeepaliveTick(
        KeepaliveTickInput(
          manager: manager,
          candidatePairs: [pair],
          sessionState: IceSessionState.running,
          now: t0,
        ),
      );

      expect(result.paths, hasLength(1));

      final again = runKeepaliveTick(
        KeepaliveTickInput(
          manager: manager,
          candidatePairs: [pair],
          sessionState: IceSessionState.running,
          now: t0.add(const Duration(seconds: 5)),
        ),
      );
      expect(again.paths, isEmpty);
    });
  });

  group('tickAgentKeepalives', () {
    test('uses nominated pairs from valid list', () {
      final manager = KeepaliveManager();
      final nominated = pair.copyWith(nominated: true);
      final other = CandidatePair(
        local: testCandidate(
          host: '10.0.0.9',
          port: 5000,
          componentId: 1,
          priority: 50,
          foundation: 'x',
        ),
        remote: testCandidate(
          host: '192.0.2.9',
          port: 5000,
          componentId: 1,
          priority: 50,
          foundation: 'y',
        ),
      );

      var state = IceAgent.bootstrap.createInitialState(
        const IceAgentConfig(
          streamIds: ['s1'],
          localImplementation: IceImplementation.full,
          peerImplementation: IceImplementation.full,
          isInitiator: true,
        ),
      );
      state = copyAgentState(
        state,
        AgentStateCopy(
          lists: AgentListsCopy(
            validListSet: ValidListSet(
              lists: {
                's1': ValidList(pairs: [nominated, other]),
              },
            ),
          ),
        ),
      );

      final result = IceAgent.lifecycle.tickKeepalives(
        state: state,
        manager: manager,
        now: DateTime(2020, 1, 1),
      );

      expect(result.paths, hasLength(1));
      expect(result.paths.first.pair.nominated, isTrue);
    });
  });

  group('tickCandidateBindingRefreshes', () {
    test('returns due srflx targets once per interval', () {
      final target = GatherKeepaliveTarget(
        candidate: testCandidate(
          host: '203.0.113.1',
          port: 5000,
          componentId: 1,
          priority: 100,
          foundation: 's',
          type: CandidateType.serverReflexive,
        ),
        refreshServer: const TransportAddress(host: 'stun.test', port: 3478),
        localBase: const TransportAddress(host: '10.0.0.1', port: 5000),
      );
      final state = CandidateBindingTickState();
      final t0 = DateTime(2020, 1, 1);

      final first = tickCandidateBindingRefreshes(
        CandidateBindingRefreshInput(
          state: state,
          targets: [target],
          now: t0,
          sessionState: IceSessionState.running,
        ),
      );
      expect(first, hasLength(1));

      final second = tickCandidateBindingRefreshes(
        CandidateBindingRefreshInput(
          state: state,
          targets: [target],
          now: t0.add(const Duration(seconds: 10)),
          sessionState: IceSessionState.running,
        ),
      );
      expect(second, isEmpty);
    });
  });

  group('buildTurnRefreshRequest', () {
    test('encodes Refresh request with LIFETIME and MI (§11 R10)', () {
      const txId = [4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4];
      final packet = buildTurnRefreshRequest(
        TurnRefreshRequest(
          username: 'turn-user',
          password: 'turn-pass',
          lifetimeSeconds: 600,
          transactionId: Uint8List.fromList(txId),
        ),
      );

      // RFC 8656 §17 — Refresh method 0x004 → request type 0x0004
      expect(packet[0], 0x00);
      expect(packet[1], StunMethod.refresh);
      expect(isTurnRefreshRequest(packet), isTrue);
      expect(
        verifyStunMessageIntegrity(message: packet, password: 'turn-pass'),
        isTrue,
      );
    });
  });

  group('buildGatherBindingRefreshRequest', () {
    test('encodes Binding request with FINGERPRINT only (§5.1.1.4)', () {
      const txId = [5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5];
      final packet = buildGatherBindingRefreshRequest(
        transactionId: Uint8List.fromList(txId),
      );

      expect(parseStunMessageClass(packet.first), StunClass.request);
      expect(findMessageIntegrityAttribute(packet), isNull);
      expect(verifyStunFingerprint(packet), isTrue);
    });
  });

  group('runCandidateBindingRefreshTick', () {
    test('returns srflx Binding and relayed TURN Refresh paths', () {
      final srflxTarget = GatherKeepaliveTarget(
        candidate: testCandidate(
          host: '203.0.113.1',
          port: 5000,
          componentId: 1,
          priority: 100,
          foundation: 's',
          type: CandidateType.serverReflexive,
        ),
        refreshServer: const TransportAddress(host: 'stun.test', port: 3478),
        localBase: const TransportAddress(host: '10.0.0.1', port: 5000),
      );
      final relayTarget = GatherKeepaliveTarget(
        candidate: testCandidate(
          host: '203.0.113.2',
          port: 5000,
          componentId: 1,
          priority: 90,
          foundation: 'r',
          type: CandidateType.relayed,
        ),
        refreshServer: const TransportAddress(host: 'turn.test', port: 3478),
        localBase: const TransportAddress(host: '10.0.0.1', port: 5000),
      );
      final turnServer = const TransportAddress(host: 'turn.test', port: 3478);
      final state = CandidateBindingTickState();
      final t0 = DateTime(2020, 1, 1);

      final result = runCandidateBindingRefreshTick(
        CandidateBindingRefreshInput(
          state: state,
          targets: [srflxTarget, relayTarget],
          now: t0,
          sessionState: IceSessionState.running,
          turnCredentials: {
            turnServer: const TurnServerCredentials(
              username: 'user',
              password: 'pass',
            ),
          },
        ),
      );

      expect(result.paths, hasLength(2));
      expect(isTurnRefreshRequest(result.paths.last.packet), isTrue);
      expect(
        parseStunMessageClass(result.paths.first.packet.first),
        StunClass.request,
      );
    });
  });

  group('shouldMaintainCandidateBinding', () {
    test('srflx maintained until ICE completed', () {
      expect(
        shouldMaintainCandidateBinding(
          type: CandidateType.serverReflexive,
          sessionState: IceSessionState.running,
        ),
        isTrue,
      );
      expect(
        shouldMaintainCandidateBinding(
          type: CandidateType.serverReflexive,
          sessionState: IceSessionState.completed,
        ),
        isFalse,
      );
    });
  });
}
