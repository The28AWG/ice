import 'package:ice/ice.dart';
import 'package:ice_example/demo_logger.dart';
import 'package:ice_example/ice_peer_bootstrap.dart';
import 'package:ice_example/ice_signaling_codec.dart';
import 'package:ice_example/peer_transport.dart';
import 'package:ice_example/signaling_client.dart';

/// Результат signaling exchange.
final class IcePeerExchangeResult {
  const IcePeerExchangeResult({required this.state, required this.peer});

  final IceAgentState state;
  final IceParameters peer;
}

Future<IcePeerExchangeResult> runCallerExchange({
  required DemoLogger logger,
  required SignalingClient signaling,
  required PeerTransport transport,
  required IceParameters localParams,
}) async {
  logger.info(
    'Sending offer (${localParams.candidates.length} '
    '${transport.protocol.name} candidates)',
  );
  await signaling.sendOffer(localParams);
  final answer = await signaling.waitFor('answer');
  return exchangeResultFromMessage(
    message: answer,
    transport: transport,
    isInitiator: true,
    localCredentials: localParams.credentials,
  );
}

Future<IcePeerExchangeResult> runAnswererExchange({
  required DemoLogger logger,
  required SignalingClient signaling,
  required PeerTransport transport,
  required IceParameters localParams,
}) async {
  final offer = await signaling.waitFor('offer');
  final peer = decodePeerMessage(offer, transport.protocol);
  final state = createPeerInitialState(
    isInitiator: false,
    localCandidates: transport.candidates,
    credentials: localParams.credentials,
    peerImplementation: peer.implementation,
  );
  logger.info(
    'Sending answer (${localParams.candidates.length} '
    '${transport.protocol.name} candidates)',
  );
  await signaling.sendAnswer(localParams);
  return IcePeerExchangeResult(state: state, peer: peer);
}

IcePeerExchangeResult exchangeResultFromMessage({
  required Map<String, Object?> message,
  required PeerTransport transport,
  required bool isInitiator,
  required IceCredentials localCredentials,
}) {
  final peer = decodePeerMessage(message, transport.protocol);
  final state = createPeerInitialState(
    isInitiator: isInitiator,
    localCandidates: transport.candidates,
    credentials: localCredentials,
    peerImplementation: peer.implementation,
  );
  return IcePeerExchangeResult(state: state, peer: peer);
}

IceParameters decodePeerMessage(
  Map<String, Object?> message,
  TransportProtocol localProtocol,
) {
  final raw = message['parameters'];
  if (raw is! Map<String, Object?>) {
    throw const FormatException('Missing peer parameters');
  }
  final peer = decodeIceParameters(raw);
  assertMatchingTransport(peer, localProtocol);
  peer.validate();
  return peer;
}

void assertMatchingTransport(
  IceParameters peer,
  TransportProtocol localProtocol,
) {
  for (final candidate in peer.candidates) {
    if (candidate.address.protocol != localProtocol) {
      throw StateError(
        'Peer transport mismatch: expected ${localProtocol.name}, '
        'got ${candidate.address.protocol.name}',
      );
    }
  }
}
