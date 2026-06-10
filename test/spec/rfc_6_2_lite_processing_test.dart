import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §6.2 — Lite Processing

void main() {
  const agent = LiteIceAgent();

  group('LiteIceAgent.createState', () {
    test('lite + full peer is controlled', () {
      final state = agent.createState(
        isInitiator: true,
        peerImplementation: IceImplementation.full,
        peerSupportsIce: true,
      );

      expect(state.role, IceRole.controlled);
      expect(state.sessionState, IceSessionState.running);
      expect(state.skipsOutboundChecks, isTrue);
    });

    test('lite + lite initiator is controlling', () {
      final state = agent.createState(
        isInitiator: true,
        peerImplementation: IceImplementation.lite,
        peerSupportsIce: true,
      );

      expect(state.role, IceRole.controlling);
      expect(state.peerIsLite, isTrue);
    });
  });

  group('verifyPeerIceSupport', () {
    IceParameters validPeerParams({
      IceImplementation implementation = IceImplementation.lite,
    }) {
      final address = const TransportAddress(host: '192.0.2.1', port: 5000);
      return IceParameters(
        candidates: [
          Candidate(
            address: address,
            type: CandidateType.host,
            priority: 300,
            foundation: Foundation('r'),
            base: address,
            componentId: 1,
          ),
        ],
        implementation: implementation,
        credentials: const IceCredentials(
          usernameFragment: 'peer',
          password: 'secret',
        ),
      );
    }

    test('accepts valid peer exchange', () {
      final result = verifyPeerIceSupport(validPeerParams());

      expect(result.supported, isTrue);
      expect(result.reason, isNull);
    });

    test('rejects peer without candidates', () {
      final params = IceParameters(
        candidates: const [],
        implementation: IceImplementation.full,
        credentials: const IceCredentials(
          usernameFragment: 'peer',
          password: 'secret',
        ),
      );

      final result = verifyPeerIceSupport(params);

      expect(result.supported, isFalse);
      expect(result.reason, contains('no ICE candidates'));
    });

    test('rejects invalid credentials', () {
      final params = IceParameters(
        candidates: [
          Candidate(
            address: const TransportAddress(host: '192.0.2.1', port: 5000),
            type: CandidateType.host,
            priority: 300,
            foundation: Foundation('r'),
            base: const TransportAddress(host: '192.0.2.1', port: 5000),
            componentId: 1,
          ),
        ],
        implementation: IceImplementation.full,
        credentials: const IceCredentials(usernameFragment: '', password: 'x'),
      );

      expect(
        verifyPeerIceSupport(params).supported,
        isFalse,
      );
    });
  });

  group('createStateFromPeerExchange', () {
    test('creates state after successful verify', () {
      final address = const TransportAddress(host: '192.0.2.1', port: 5000);
      final state = agent.createStateFromPeerExchange(
        isInitiator: true,
        peerParameters: IceParameters(
          candidates: [
            Candidate(
              address: address,
              type: CandidateType.host,
              priority: 300,
              foundation: Foundation('r'),
              base: address,
              componentId: 1,
            ),
          ],
          implementation: IceImplementation.lite,
          credentials: const IceCredentials(
            usernameFragment: 'peer',
            password: 'secret',
          ),
        ),
      );

      expect(state.role, IceRole.controlling);
      expect(state.peerSupportsIce, isTrue);
    });

    test('throws when peer ICE unsupported', () {
      expect(
        () => agent.createStateFromPeerExchange(
          isInitiator: true,
          peerParameters: const IceParameters(
            candidates: [],
            implementation: IceImplementation.full,
            credentials: IceCredentials(
              usernameFragment: 'peer',
              password: 'secret',
            ),
          ),
        ),
        throwsA(isA<PeerIceUnsupportedException>()),
      );
    });
  });

  group('concludeLiteToLiteIfReady', () {
    test('controlling lite concludes without checks', () {
      final state = agent.createState(
        isInitiator: true,
        peerImplementation: IceImplementation.lite,
        peerSupportsIce: true,
      );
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

      final outcome = agent.concludeLiteToLiteIfReady(
        state: state,
        streamId: 's1',
        local: [local],
        remote: [remote],
      );

      expect(outcome, isNotNull);
      expect(outcome!.sessionState, IceSessionState.completed);
    });

    test('returns null when peerSupportsIce is false', () {
      final state = LiteIceAgentState(
        role: IceRole.controlling,
        peerImplementation: IceImplementation.lite,
        sessionState: IceSessionState.running,
        peerSupportsIce: false,
      );

      expect(
        agent.concludeLiteToLiteIfReady(
          state: state,
          streamId: 's1',
          local: const [],
          remote: const [],
        ),
        isNull,
      );
    });

    test('returns null for lite + full', () {
      final state = agent.createState(
        isInitiator: true,
        peerImplementation: IceImplementation.full,
        peerSupportsIce: true,
      );

      expect(
        agent.concludeLiteToLiteIfReady(
          state: state,
          streamId: 's1',
          local: const [],
          remote: const [],
        ),
        isNull,
      );
    });
  });

  group('LiteAgentSession bootstrap', () {
    test('createLiteAgentFromLocalExchange holds local candidates', () {
      final exchange = prepareLiteIceParametersForExchange(
        const LiteExchangePrepare(
          gatherInput: LiteGatherInput(
            hosts: ['10.0.0.1'],
            componentIds: [1],
          ),
          credentials: IceCredentials(
            usernameFragment: 'lite',
            password: 'secret',
          ),
        ),
      );
      final session = createLiteAgentFromLocalExchange(
        exchange: exchange,
        isInitiator: false,
        streamIds: ['s1'],
      );

      expect(session.localCandidates, hasLength(1));
      expect(session.agentState.skipsOutboundChecks, isTrue);
      expect(session.sessionState, IceSessionState.running);
    });

    test('beginLitePeerExchange concludes lite+lite without checks', () {
      final localExchange = prepareLiteIceParametersForExchange(
        const LiteExchangePrepare(
          gatherInput: LiteGatherInput(
            hosts: ['10.0.0.1'],
            componentIds: [1],
          ),
          credentials: IceCredentials(
            usernameFragment: 'L',
            password: 'local',
          ),
        ),
      );
      var session = createLiteAgentFromLocalExchange(
        exchange: localExchange,
        isInitiator: true,
        streamIds: ['s1'],
      );

      final peerExchange = prepareLiteIceParametersForExchange(
        const LiteExchangePrepare(
          gatherInput: LiteGatherInput(
            hosts: ['192.0.2.1'],
            componentIds: [1],
          ),
          credentials: IceCredentials(
            usernameFragment: 'R',
            password: 'peer',
          ),
        ),
      );
      final result = beginLitePeerExchange(
        session: session,
        streamId: 's1',
        peerParameters: peerExchange.parameters,
      );
      session = result.session;

      expect(result.liteToLiteConclusion, isNotNull);
      expect(session.sessionState, IceSessionState.completed);
      expect(
        session.validListSet.validListFor('s1').pairs,
        hasLength(1),
      );
    });

    test('beginLitePeerExchange keeps Running for lite+full', () {
      final localExchange = prepareLiteIceParametersForExchange(
        const LiteExchangePrepare(
          gatherInput: LiteGatherInput(
            hosts: ['10.0.0.1'],
            componentIds: [1],
          ),
          credentials: IceCredentials(
            usernameFragment: 'L',
            password: 'local',
          ),
        ),
      );
      final session = createLiteAgentFromLocalExchange(
        exchange: localExchange,
        isInitiator: false,
        streamIds: ['s1'],
      );
      final remote = testCandidate(
        host: '192.0.2.1',
        port: 5000,
        componentId: 1,
        priority: 400,
        foundation: 'r',
      );
      final result = beginLitePeerExchange(
        session: session,
        streamId: 's1',
        peerParameters: IceParameters(
          candidates: [remote],
          implementation: IceImplementation.full,
          credentials: const IceCredentials(
            usernameFragment: 'R',
            password: 'peer',
          ),
        ),
      );

      expect(result.liteToLiteConclusion, isNull);
      expect(result.session.sessionState, IceSessionState.running);
      expect(result.session.agentState.role, IceRole.controlled);
    });
  });
}
