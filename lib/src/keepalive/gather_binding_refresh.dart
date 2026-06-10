import 'dart:math';
import 'dart:typed_data';

import 'package:ice/src/connectivity/stun_attribute_codec.dart';
import 'package:ice/src/connectivity/stun_constants.dart';
import 'package:ice/src/connectivity/stun_crc32.dart';

/// STUN Binding request для refresh srflx binding (§5.1.1.4, RFC 5389).
Uint8List buildGatherBindingRefreshRequest({Uint8List? transactionId}) {
  final txId = transactionId ?? _randomTransactionId();
  final header = BytesBuilder()
    ..add(
      buildStunMessageType(
        method: StunMethod.binding,
        messageClass: StunClass.request,
      ),
    )
    ..addByte(0)
    ..addByte(0)
    ..addByte(StunMagicCookie.value >> 24)
    ..addByte((StunMagicCookie.value >> 16) & 0xFF)
    ..addByte((StunMagicCookie.value >> 8) & 0xFF)
    ..addByte(StunMagicCookie.value & 0xFF)
    ..add(txId);

  final withHeader = header.toBytes();
  final crc = stunCrc32(withHeader) ^ StunFingerprintXor.value;
  final fingerprintBytes = Uint8List(4)
    ..[0] = (crc >> 24) & 0xFF
    ..[1] = (crc >> 16) & 0xFF
    ..[2] = (crc >> 8) & 0xFF
    ..[3] = crc & 0xFF;
  final fingerprintAttr = encodeStunAttribute(
    StunAttributeType.fingerprint,
    fingerprintBytes,
  );

  final message = Uint8List.fromList([...withHeader, ...fingerprintAttr]);
  final bodyLength = message.length - 20;
  message[2] = bodyLength >> 8;
  message[3] = bodyLength & 0xFF;
  return message;
}

Uint8List _randomTransactionId() {
  final random = Random.secure();
  final id = Uint8List(12);
  for (var i = 0; i < id.length; i++) {
    id[i] = random.nextInt(256);
  }
  return id;
}
