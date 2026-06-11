import 'package:ice/src/types/transport_protocol.dart';

/// Transport address: IP + port + protocol (§4).
///
/// RFC 8445
/// [§4](https://datatracker.ietf.org/doc/html/rfc8445#section-4).
///
/// Spec: `docs/spec/sections/4_terminology.md`.
/// Tests: `test/unit/rfc_4_terminology_types_test.dart`.
///
/// ```dart
/// const addr = TransportAddress(host: '192.0.2.1', port: 9_000);
/// ```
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

  /// Хеш по host, port и protocol.
  @override
  int get hashCode => Object.hash(host, port, protocol);

  /// Формат host:port (protocol).
  @override
  String toString() => '$host:$port (${protocol.name})';
}
