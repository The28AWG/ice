import 'dart:typed_data';

import 'package:ice/ice.dart';

/// Входящий пакет на transport endpoint.
final class InboundPacket {
  const InboundPacket({
    required this.bytes,
    required this.source,
    required this.destination,
  });

  final Uint8List bytes;
  final TransportAddress source;
  final TransportAddress destination;
}

/// Transport для ICE checks и прямого обмена данными.
abstract interface class PeerTransport {
  List<Candidate> get candidates;
  TransportAddress get listenAddress;
  TransportProtocol get protocol;

  void start(void Function(InboundPacket packet) onInbound);

  Future<void> sendBytes(
    Uint8List bytes,
    TransportAddress destination, {
    TransportAddress? from,
  });

  Future<void> close();
}

/// Режим transport для CLI.
enum PeerTransportMode {
  udp,
  tcp;

  TransportProtocol get protocol => switch (this) {
        PeerTransportMode.udp => TransportProtocol.udp,
        PeerTransportMode.tcp => TransportProtocol.tcp,
      };

  static PeerTransportMode parse(String? raw) => switch (raw?.toLowerCase()) {
        'tcp' => PeerTransportMode.tcp,
        _ => PeerTransportMode.udp,
      };
}
