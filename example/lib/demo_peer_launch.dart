import 'package:ice_example/peer_bind_config.dart';
import 'package:ice_example/peer_transport.dart';

/// Параметры запуска ICE peer (caller / answerer).
final class DemoPeerLaunch {
  const DemoPeerLaunch({
    required this.role,
    required this.isInitiator,
    required this.signalUrl,
    required this.transportMode,
    required this.bind,
    this.icePort,
  });

  final String role;
  final bool isInitiator;
  final String signalUrl;
  final PeerTransportMode transportMode;
  final PeerBindConfig bind;

  /// Фиксированный ICE listen-порт; `null` — ephemeral (ОС).
  final int? icePort;
}
