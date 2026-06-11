import 'dart:typed_data';

import 'package:ice/src/connectivity/stun_address_codec.dart';
import 'package:ice/src/connectivity/stun_attribute_codec.dart';
import 'package:ice/src/connectivity/stun_constants.dart';
import 'package:ice/src/connectivity/stun_response_parser.dart';
import 'package:ice/src/keepalive/gather_binding_refresh.dart';
import 'package:ice/src/types/transport_address.dart';

/// STUN ALTERNATE-SERVER attribute — игнорируется при gathering.
///
/// RFC 5389; RFC 8445
/// [§5.1.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.2).
const int stunAlternateServerAttribute = 0x8023;

/// Строит unauthenticated STUN Binding request для gathering.
///
/// RFC 5389
/// [§6](https://datatracker.ietf.org/doc/html/rfc5389#section-6);
/// RFC 8445
/// [§5.1.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.2).
///
/// Spec: `docs/spec/sections/5_1_1_gathering.md`.
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
Uint8List buildGatherStunBindingRequest({Uint8List? transactionId}) =>
    buildGatherBindingRefreshRequest(transactionId: transactionId);

/// Парсит mapped address из gathering Binding response.
///
/// Поддерживает XOR-MAPPED-ADDRESS и legacy MAPPED-ADDRESS.
///
/// RFC 5389
/// [§15](https://datatracker.ietf.org/doc/html/rfc5389#section-15);
/// RFC 8445
/// [§5.1.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.2).
///
/// Spec: `docs/spec/sections/5_1_1_gathering.md`.
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
TransportAddress? parseGatherBindingMappedAddress(Uint8List message) {
  final parsed = parseStunBindingResponse(message);
  if (!parsed.isSuccess) {
    return null;
  }
  return parsed.mappedAddress;
}

/// Строит success response с legacy MAPPED-ADDRESS для backwards-compat тестов.
///
/// RFC 5389
/// [§15](https://datatracker.ietf.org/doc/html/rfc5389#section-15).
///
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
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
