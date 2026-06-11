import 'dart:typed_data';

import 'package:ice/src/connectivity/pending_connectivity_check.dart';
import 'package:ice/src/types/transport_address.dart';

/// ICMP hard error, полученный при connectivity check.
///
/// RFC 8445
/// [§7.2.5.2.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.2.2).
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
final class ConnectivityIcmpError {
  const ConnectivityIcmpError({
    required this.type,
    required this.code,
    required this.payloadAfterHeader,
  });

  final int type;
  final int code;
  final Uint8List payloadAfterHeader;
}

/// Embedded UDP datagram из ICMP error payload (IPv4).
///
/// RFC 8445
/// [§7.2.5.2.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.2.2);
/// embedded IP/UDP header format — RFC 792.
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
final class EmbeddedUdpDatagram {
  const EmbeddedUdpDatagram({required this.source, required this.destination});

  final TransportAddress source;
  final TransportAddress destination;
}

/// Type 3 codes 2–4 — hard destination unreachable для ICE.
///
/// RFC 8445
/// [§7.2.5.2.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.2.2).
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
bool isHardIcmpDestinationUnreachable({required int type, required int code}) =>
    type == 3 && (code == 2 || code == 3 || code == 4);

/// Парсит embedded IPv4/UDP header из ICMP error payload.
///
/// RFC 8445
/// [§7.2.5.2.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.2.2);
/// IPv4 header — RFC 792.
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
EmbeddedUdpDatagram? parseEmbeddedUdpV4(Uint8List payloadAfterIcmpHeader) {
  if (payloadAfterIcmpHeader.length < 28) {
    return null;
  }
  final ipHdrLen = (payloadAfterIcmpHeader.first & 0x0F) * 4;
  if (ipHdrLen < 20 || payloadAfterIcmpHeader.length < ipHdrLen + 8) {
    return null;
  }

  final srcHost = _ipv4Host(payloadAfterIcmpHeader, 12);
  final destHost = _ipv4Host(payloadAfterIcmpHeader, 16);
  final udpOffset = ipHdrLen;
  final srcPort = _port(payloadAfterIcmpHeader, udpOffset);
  final destPort = _port(payloadAfterIcmpHeader, udpOffset + 2);

  return EmbeddedUdpDatagram(
    source: TransportAddress(host: srcHost, port: srcPort),
    destination: TransportAddress(host: destHost, port: destPort),
  );
}

/// Валидирует ICMP error для pending connectivity check.
///
/// RFC 8445
/// [§7.2.5.2.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.2.2),
/// §19 (ICMP processing).
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
bool validateIcmpErrorForPendingCheck({
  required ConnectivityIcmpError icmp,
  required PendingConnectivityCheck pending,
}) {
  if (!isHardIcmpDestinationUnreachable(type: icmp.type, code: icmp.code)) {
    return false;
  }

  final embedded = parseEmbeddedUdpV4(icmp.payloadAfterHeader);
  if (embedded == null) {
    return false;
  }

  final destMatches =
      _sameAddress(embedded.destination, pending.requestDestination) ||
      _sameAddress(embedded.destination, pending.requestSource);
  if (!destMatches) {
    return false;
  }

  return embedded.source.host == pending.requestSource.host;
}

String _ipv4Host(Uint8List data, int offset) =>
    '${data[offset]}.${data[offset + 1]}.${data[offset + 2]}.${data[offset + 3]}';

int _port(Uint8List data, int offset) => (data[offset] << 8) | data[offset + 1];

bool _sameAddress(TransportAddress a, TransportAddress b) =>
    a.host == b.host && a.port == b.port && a.protocol == b.protocol;
