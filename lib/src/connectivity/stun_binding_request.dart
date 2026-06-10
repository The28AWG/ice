import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:ice/src/connectivity/connectivity_binding_request.dart';
import 'package:ice/src/connectivity/stun_attribute_codec.dart';
import 'package:ice/src/connectivity/stun_binding_request_attrs.dart';
import 'package:ice/src/connectivity/stun_constants.dart';
import 'package:ice/src/connectivity/stun_wire_finalize.dart';

export 'package:ice/src/connectivity/connectivity_binding_request.dart';

/// Строит STUN Binding request с ICE extensions (§7.2.4, §7.1).
Uint8List buildConnectivityBindingRequest(ConnectivityBindingRequest request) {
  final transactionId = request.transactionId ?? _randomTransactionId();
  final attributes = buildConnectivityBindingAttributes(request);

  final builder = BytesBuilder()
    ..add(
      _buildHeader(
        messageLength: _attributesLength(attributes) + 24,
        transactionId: transactionId,
      ),
    );
  for (final attribute in attributes) {
    builder.add(attribute);
  }
  builder.add(
    encodeStunAttribute(StunAttributeType.messageIntegrity, Uint8List(20)),
  );

  return finalizeStunWithIntegrityAndFingerprint(
    withIntegrityPlaceholder: builder.toBytes(),
    integrityKey: utf8.encode(request.remoteCredentials.password),
  );
}

Uint8List _randomTransactionId() {
  final random = Random.secure();
  final id = Uint8List(12);
  for (var i = 0; i < id.length; i++) {
    id[i] = random.nextInt(256);
  }
  return id;
}

Uint8List _buildHeader({
  required int messageLength,
  required Uint8List transactionId,
}) {
  final type = buildStunMessageType(
    method: StunMethod.binding,
    messageClass: StunClass.request,
  );
  return Uint8List.fromList([
    type.first,
    type[1],
    messageLength >> 8,
    messageLength & 0xFF,
    StunMagicCookie.value >> 24,
    (StunMagicCookie.value >> 16) & 0xFF,
    (StunMagicCookie.value >> 8) & 0xFF,
    StunMagicCookie.value & 0xFF,
    ...transactionId,
  ]);
}

int _attributesLength(List<List<int>> attributes) {
  var length = 0;
  for (final attribute in attributes) {
    length += attribute.length;
  }
  return length;
}
