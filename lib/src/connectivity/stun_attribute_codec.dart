import 'dart:typed_data';

import 'package:ice/src/connectivity/stun_constants.dart';

/// Кодирует STUN attribute TLV (type, length, value, padding).
///
/// RFC 5389
/// [§15](https://datatracker.ietf.org/doc/html/rfc5389#section-15).
///
/// Spec: `docs/spec/sections/7_1_stun_extensions.md`.
/// Tests: `test/spec/rfc_16_stun_attributes_test.dart`.
Uint8List encodeStunAttribute(int type, Uint8List value) {
  final paddedLength = (value.length + 3) & ~3;
  final buffer = BytesBuilder()
    ..addByte(type >> 8)
    ..addByte(type & 0xFF)
    ..addByte(value.length >> 8)
    ..addByte(value.length & 0xFF)
    ..add(value);
  final padding = paddedLength - value.length;
  for (var i = 0; i < padding; i++) {
    buffer.addByte(0);
  }
  return buffer.toBytes();
}

/// Кодирует STUN attribute с 32-bit unsigned big-endian value.
///
/// RFC 5389
/// [§15](https://datatracker.ietf.org/doc/html/rfc5389#section-15).
///
/// Tests: `test/spec/rfc_16_stun_attributes_test.dart`.
Uint8List encodeUint32Attribute(int type, int value) {
  final bytes = Uint8List(4)
    ..[0] = (value >> 24) & 0xFF
    ..[1] = (value >> 16) & 0xFF
    ..[2] = (value >> 8) & 0xFF
    ..[3] = value & 0xFF;
  return encodeStunAttribute(type, bytes);
}

/// Кодирует STUN attribute с 64-bit unsigned big-endian value.
///
/// RFC 5389
/// [§15](https://datatracker.ietf.org/doc/html/rfc5389#section-15).
///
/// Tests: `test/spec/rfc_16_stun_attributes_test.dart`.
Uint8List encodeUint64Attribute(int type, int value) {
  final bytes = Uint8List(8)
    ..[0] = (value >> 56) & 0xFF
    ..[1] = (value >> 48) & 0xFF
    ..[2] = (value >> 40) & 0xFF
    ..[3] = (value >> 32) & 0xFF
    ..[4] = (value >> 24) & 0xFF
    ..[5] = (value >> 16) & 0xFF
    ..[6] = (value >> 8) & 0xFF
    ..[7] = value & 0xFF;
  return encodeStunAttribute(type, bytes);
}

/// Кодирует STUN attribute без value (length 0).
///
/// RFC 5389
/// [§15](https://datatracker.ietf.org/doc/html/rfc5389#section-15).
///
/// Tests: `test/spec/rfc_16_stun_attributes_test.dart`.
Uint8List encodeEmptyAttribute(int type) =>
    encodeStunAttribute(type, Uint8List(0));

/// Декодирует uint32 big-endian из STUN attribute value.
///
/// RFC 5389
/// [§15](https://datatracker.ietf.org/doc/html/rfc5389#section-15).
///
/// Tests: `test/spec/rfc_16_stun_attributes_test.dart`.
int decodeUint32(Uint8List value) =>
    (value.first << 24) | (value[1] << 16) | (value[2] << 8) | value[3];

/// Декодирует uint64 big-endian из STUN attribute value.
///
/// RFC 5389
/// [§15](https://datatracker.ietf.org/doc/html/rfc5389#section-15).
///
/// Tests: `test/spec/rfc_16_stun_attributes_test.dart`.
int decodeUint64(Uint8List value) =>
    (value.first << 56) |
    (value[1] << 48) |
    (value[2] << 40) |
    (value[3] << 32) |
    (value[4] << 24) |
    (value[5] << 16) |
    (value[6] << 8) |
    value[7];

/// Парсит STUN attributes из сообщения (после 20-byte header).
///
/// RFC 5389
/// [§6](https://datatracker.ietf.org/doc/html/rfc5389#section-6).
///
/// Spec: `docs/spec/sections/7_1_stun_extensions.md`.
/// Tests: `test/spec/rfc_16_stun_attributes_test.dart`.
Map<int, Uint8List> decodeStunAttributes(Uint8List message) {
  final result = <int, Uint8List>{};
  var offset = 20;
  while (offset + 4 <= message.length) {
    final type = (message[offset] << 8) | message[offset + 1];
    final length = (message[offset + 2] << 8) | message[offset + 3];
    offset += 4;
    final end = offset + length;
    if (end > message.length) {
      break;
    }
    result[type] = Uint8List.fromList(message.sublist(offset, end));
    final padded = (length + 3) & ~3;
    offset += padded;
  }
  return result;
}

/// Возвращает true для ICE-specific STUN attributes.
///
/// RFC 8445
/// [§16](https://datatracker.ietf.org/doc/html/rfc8445#section-16).
///
/// Spec: `docs/spec/sections/16_stun_attributes.md`.
/// Tests: `test/spec/rfc_16_stun_attributes_test.dart`.
bool isIceAttribute(int type) =>
    type == StunAttributeType.priority ||
    type == StunAttributeType.useCandidate ||
    type == StunAttributeType.iceControlled ||
    type == StunAttributeType.iceControlling;
