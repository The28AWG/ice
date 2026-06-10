import 'dart:typed_data';

import 'package:ice/src/connectivity/stun_constants.dart';

/// Кодирует STUN attribute TLV (RFC 5389).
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

Uint8List encodeUint32Attribute(int type, int value) {
  final bytes = Uint8List(4)
    ..[0] = (value >> 24) & 0xFF
    ..[1] = (value >> 16) & 0xFF
    ..[2] = (value >> 8) & 0xFF
    ..[3] = value & 0xFF;
  return encodeStunAttribute(type, bytes);
}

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

Uint8List encodeEmptyAttribute(int type) =>
    encodeStunAttribute(type, Uint8List(0));

/// Декодирует uint32 BE из attribute value.
int decodeUint32(Uint8List value) =>
    (value.first << 24) | (value[1] << 16) | (value[2] << 8) | value[3];

/// Декодирует uint64 BE из attribute value.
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

bool isIceAttribute(int type) =>
    type == StunAttributeType.priority ||
    type == StunAttributeType.useCandidate ||
    type == StunAttributeType.iceControlled ||
    type == StunAttributeType.iceControlling;
