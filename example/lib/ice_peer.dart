import 'package:ice_example/demo_logger.dart';
import 'package:ice_example/ice_peer_runner.dart';
import 'package:ice_example/peer_transport.dart';
import 'package:ice_example/signaling_client.dart';

/// ICE peer: signaling + connectivity checks + прямой обмен данными.
final class IcePeer {
  const IcePeer({
    required this.isInitiator,
    required this.logger,
    required this.signaling,
    required this.transport,
  });

  final bool isInitiator;
  final DemoLogger logger;
  final SignalingClient signaling;
  final PeerTransport transport;

  Future<void> run() => runIcePeer(this);
}
