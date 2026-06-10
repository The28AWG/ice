import 'dart:typed_data';

import 'package:ice/ice.dart';
import 'package:test/test.dart';

import '../fixtures/candidate_fixtures.dart';

// RFC 8445 §7.3.1.2 — Relay mapped / XOR-PEER-ADDRESS

void main() {
  const txId = [4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4];
  const peer = TransportAddress(host: '192.0.2.5', port: 6000);
  const relaySeen = TransportAddress(host: '198.51.100.1', port: 3478);

  group('resolveRelayBindingPeerAddress', () {
    test('returns source when not via relay', () {
      expect(
        resolveRelayBindingPeerAddress(
          viaRelay: false,
          sourceAddress: peer,
        ),
        peer,
      );
    });

    test('uses relayPeerAddress when via relay', () {
      expect(
        resolveRelayBindingPeerAddress(
          viaRelay: true,
          sourceAddress: relaySeen,
          relayPeerAddress: peer,
        ),
        peer,
      );
    });

    test('parses XOR-PEER-ADDRESS from TURN wrapper packet', () {
      final turnPacket = _minimalTurnPacketWithXorPeer(peer, txId);
      expect(
        resolveRelayBindingPeerAddress(
          viaRelay: true,
          sourceAddress: relaySeen,
          turnPacket: turnPacket,
        ),
        peer,
      );
    });
  });

  group('handleIncomingBindingRequest relay', () {
    test('response XOR-MAPPED uses peer source from relay (§7.3.1.2)', () {
      final local = testCandidate(
        host: '10.0.0.1',
        port: 5000,
        componentId: 1,
        priority: 300,
        foundation: 'l',
        type: CandidateType.relayed,
      );
      final request = buildConnectivityBindingRequest(
        ConnectivityBindingRequest(
          pair: CandidatePair(
            local: testCandidate(
              host: '192.0.2.1',
              port: 5000,
              componentId: 1,
              priority: 300,
              foundation: 'r',
            ),
            remote: local,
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
          receivedOn: local.base,
          sourceAddress: relaySeen,
          mappedAddress: relaySeen,
          streamId: 's1',
          localRole: IceRole.controlled,
          tiebreaker: 2,
          localCredentials: const IceCredentials(
            usernameFragment: 'L',
            password: 'localpass',
          ),
          viaRelay: true,
          relayPeerAddress: peer,
        ),
        state: StunServerState(
          checklistSet: const ChecklistSet(checklists: []),
          triggeredQueues: {},
          localCandidates: [local],
          remoteCandidates: [],
        ),
      );

      expect(outcome, isNotNull);
      final parsed = parseStunBindingResponse(outcome!.responsePacket);
      expect(parsed.mappedAddress, peer);
    });
  });
}

Uint8List _minimalTurnPacketWithXorPeer(
  TransportAddress peer,
  List<int> transactionId,
) {
  final tx = Uint8List.fromList(transactionId);
  final peerAttr = encodeXorPeerAddressAttribute(peer, tx);
  final bodyLength = peerAttr.length;
  return Uint8List.fromList([
    0x00,
    0x01,
    bodyLength >> 8,
    bodyLength & 0xFF,
    StunMagicCookie.value >> 24,
    (StunMagicCookie.value >> 16) & 0xFF,
    (StunMagicCookie.value >> 8) & 0xFF,
    StunMagicCookie.value & 0xFF,
    ...tx,
    ...peerAttr,
  ]);
}
