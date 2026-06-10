import 'dart:typed_data';

import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §15 — Lite + Full integration (§6.2, §7.3.2, §8.2, §12.1.1)

void main() {
  const streamId = 's1';

  final liteLocal = testCandidate(
    host: '10.0.0.1',
    port: 5000,
    componentId: 1,
    priority: 300,
    foundation: 'lite',
  );
  final fullRemote = testCandidate(
    host: '192.0.2.1',
    port: 5000,
    componentId: 1,
    priority: 400,
    foundation: 'full',
  );

  group('lite controlled + full controlling nomination', () {
    test('USE-CANDIDATE completes lite session and enables data send', () {
      var liteSession = createLiteAgentFromLocalExchange(
        exchange: LiteExchangePrepareResult(
          parameters: IceParameters(
            candidates: [liteLocal],
            implementation: IceImplementation.lite,
            credentials: const IceCredentials(
              usernameFragment: 'L',
              password: 'localpass',
            ),
          ),
          defaultCandidates: {1: liteLocal},
        ),
        isInitiator: false,
        streamIds: [streamId],
      );
      liteSession = beginLitePeerExchange(
        session: liteSession,
        streamId: streamId,
        peerParameters: IceParameters(
          candidates: [fullRemote],
          implementation: IceImplementation.full,
          credentials: const IceCredentials(
            usernameFragment: 'R',
            password: 'peerpass',
          ),
        ),
      ).session;

      expect(liteSession.sessionState, IceSessionState.running);
      expect(
        resolveLiteDataSendPath(
          session: liteSession,
          streamId: streamId,
          componentId: 1,
        ),
        isNull,
      );

      const txId = [3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3];
      final request = buildConnectivityBindingRequest(
        ConnectivityBindingRequest(
          pair: CandidatePair(local: fullRemote, remote: liteLocal),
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

      final binding = handleLiteIncomingBinding(
        session: liteSession,
        context: IncomingBindingContext(
          packet: request,
          receivedOn: liteLocal.address,
          sourceAddress: fullRemote.address,
          mappedAddress: fullRemote.address,
          streamId: streamId,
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
      );

      expect(binding, isNotNull);
      expect(binding!.session.sessionState, IceSessionState.completed);

      final path = resolveLiteDataSendPath(
        session: binding.session,
        streamId: streamId,
        componentId: 1,
      );
      expect(path?.destination.host, '192.0.2.1');
      expect(path?.pair.nominated, isTrue);
    });
  });
}
