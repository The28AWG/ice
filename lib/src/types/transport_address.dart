import 'package:ice/src/types/transport_protocol.dart';

/// Transport address: IP + port + protocol (§4).
final class TransportAddress {
  const TransportAddress({
    required this.host,
    required this.port,
    this.protocol = TransportProtocol.udp,
  });

  final String host;
  final int port;
  final TransportProtocol protocol;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransportAddress &&
          host == other.host &&
          port == other.port &&
          protocol == other.protocol;

  @override
  int get hashCode => Object.hash(host, port, protocol);

  @override
  String toString() => '$host:$port (${protocol.name})';
}
