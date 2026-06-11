import 'dart:typed_data';

import 'package:ice/src/connectivity/stun_attribute_codec.dart';
import 'package:ice/src/connectivity/stun_constants.dart';
import 'package:ice/src/connectivity/stun_response_parser.dart';
import 'package:ice/src/types/transport_address.dart';

/// Парсит XOR-PEER-ADDRESS из STUN/TURN пакета.
///
/// RFC 5766 (TURN); RFC 8445
/// [§7.3.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3.1.2).
///
/// Spec: `docs/spec/sections/7_3_stun_server.md`.
/// Tests: `test/spec/rfc_7_3_1_2_relay_mapped_test.dart`.
TransportAddress? parseXorPeerAddressFromPacket(Uint8List packet) {
  if (packet.length < 20) {
    return null;
  }
  final attrs = decodeStunAttributes(packet);
  final attr = attrs[StunAttributeType.xorPeerAddress];
  if (attr == null) {
    return null;
  }
  final txId = Uint8List.fromList(packet.sublist(8, 20));
  return decodeXorMappedAddress(attr, txId);
}

/// Определяет peer source address для relayed Binding request.
///
/// [relayPeerAddress] — из ChannelData bind или TURN Data Indication.
/// [turnPacket] — TURN-обёртка с XOR-PEER-ADDRESS.
///
/// RFC 8445
/// [§7.3.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3.1.2).
///
/// Spec: `docs/spec/sections/7_3_stun_server.md`.
/// Tests: `test/spec/rfc_7_3_1_2_relay_mapped_test.dart`.
TransportAddress resolveRelayBindingPeerAddress({
  required bool viaRelay,
  required TransportAddress sourceAddress,
  TransportAddress? relayPeerAddress,
  Uint8List? turnPacket,
}) {
  if (!viaRelay) {
    return sourceAddress;
  }
  if (relayPeerAddress != null) {
    return relayPeerAddress;
  }
  if (turnPacket != null) {
    final parsed = parseXorPeerAddressFromPacket(turnPacket);
    if (parsed != null) {
      return parsed;
    }
  }
  return sourceAddress;
}

/// XOR-MAPPED-ADDRESS для ответа на relayed candidate Binding.
///
/// RFC 8445
/// [§7.3.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3.1.2).
///
/// Spec: `docs/spec/sections/7_3_stun_server.md`.
/// Tests: `test/spec/rfc_7_3_1_2_relay_mapped_test.dart`.
TransportAddress resolveRelayBindingMappedAddress({
  required bool viaRelay,
  required TransportAddress mappedAddress,
  required TransportAddress peerSource,
}) => viaRelay ? peerSource : mappedAddress;

/// Кодирует XOR-PEER-ADDRESS attribute (тесты, TURN fixtures).
///
/// RFC 5766 (TURN); RFC 5389
/// [§15](https://datatracker.ietf.org/doc/html/rfc5389#section-15).
///
/// Tests: `test/spec/rfc_7_3_1_2_relay_mapped_test.dart`.
List<int> encodeXorPeerAddressAttribute(
  TransportAddress address,
  Uint8List transactionId,
) {
  final xorMapped = encodeXorMappedAddress(address, transactionId);
  final bytes = Uint8List.fromList(xorMapped);
  bytes[0] = StunAttributeType.xorPeerAddress >> 8;
  bytes[1] = StunAttributeType.xorPeerAddress & 0xFF;
  return bytes;
}
