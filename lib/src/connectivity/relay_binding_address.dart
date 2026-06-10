import 'dart:typed_data';

import 'package:ice/src/connectivity/stun_attribute_codec.dart';
import 'package:ice/src/connectivity/stun_constants.dart';
import 'package:ice/src/connectivity/stun_response_parser.dart';
import 'package:ice/src/types/transport_address.dart';

/// Парсит XOR-PEER-ADDRESS из STUN/TURN пакета (RFC 5766, §7.3.1.2).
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

/// Peer source для relayed Binding request (§7.3.1.2).
///
/// [relayPeerAddress] — из ChannelData bind или внешнего TURN Data Indication.
/// [turnPacket] — TURN-обёртка с XOR-PEER-ADDRESS (Data Indication).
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

/// XOR-MAPPED-ADDRESS для ответа на relayed candidate (§7.3.1.2).
TransportAddress resolveRelayBindingMappedAddress({
  required bool viaRelay,
  required TransportAddress mappedAddress,
  required TransportAddress peerSource,
}) =>
    viaRelay ? peerSource : mappedAddress;

/// Кодирует XOR-PEER-ADDRESS attribute (тесты, TURN fixtures).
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
