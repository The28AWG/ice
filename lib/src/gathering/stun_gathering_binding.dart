import 'dart:typed_data';

import 'package:ice/src/connectivity/stun_address_codec.dart';
import 'package:ice/src/connectivity/stun_attribute_codec.dart';
import 'package:ice/src/connectivity/stun_constants.dart';
import 'package:ice/src/connectivity/stun_response_parser.dart';
import 'package:ice/src/keepalive/gather_binding_refresh.dart';
import 'package:ice/src/types/transport_address.dart';

/// STUN ALTERNATE-SERVER (RFC 5389) — игнорируется при gathering (§5.1.1.2).
const int stunAlternateServerAttribute = 0x8023;

/// Unauthenticated Binding для gathering (§5.1.1.2, RFC 5389).
Uint8List buildGatherStunBindingRequest({Uint8List? transactionId}) =>
    buildGatherBindingRefreshRequest(transactionId: transactionId);

/// Парсит mapped address; поддерживает XOR и legacy MAPPED (RFC 5389 §7.2.3).
TransportAddress? parseGatherBindingMappedAddress(Uint8List message) {
  final parsed = parseStunBindingResponse(message);
  if (!parsed.isSuccess) {
    return null;
  }
  return parsed.mappedAddress;
}

/// Success response с legacy MAPPED-ADDRESS для тестов backwards-compat.
Uint8List buildLegacyGatherBindingResponse({
  required Uint8List transactionId,
  required TransportAddress mappedAddress,
  TransportAddress? alternateServer,
}) {
  final typeBytes = buildStunMessageType(
    method: StunMethod.binding,
    messageClass: StunClass.successResponse,
  );
  final attrs = <Uint8List>[
    encodeStunAttribute(
      StunAttributeType.mappedAddress,
      encodeMappedAddressValue(mappedAddress),
    ),
  ];
  if (alternateServer != null) {
    attrs.add(
      encodeStunAttribute(
        stunAlternateServerAttribute,
        encodeMappedAddressValue(alternateServer),
      ),
    );
  }
  final body = attrs.expand((a) => a).toList();
  return Uint8List.fromList([
    typeBytes.first,
    typeBytes[1],
    body.length >> 8,
    body.length & 0xFF,
    StunMagicCookie.value >> 24,
    (StunMagicCookie.value >> 16) & 0xFF,
    (StunMagicCookie.value >> 8) & 0xFF,
    StunMagicCookie.value & 0xFF,
    ...transactionId,
    ...body,
  ]);
}
