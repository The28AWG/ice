import 'dart:typed_data';

import 'package:ice/src/connectivity/stun_address_codec.dart';
import 'package:ice/src/connectivity/stun_attribute_codec.dart';
import 'package:ice/src/connectivity/stun_constants.dart';
import 'package:ice/src/types/transport_address.dart';

/// Распарсенный STUN Binding response.
final class StunBindingResponse {
  const StunBindingResponse({
    required this.isSuccess,
    this.mappedAddress,
    this.errorCode,
  });

  final bool isSuccess;
  final TransportAddress? mappedAddress;
  final int? errorCode;
}

/// Парсит Binding success/error response (RFC 5389).
StunBindingResponse parseStunBindingResponse(Uint8List message) {
  if (message.length < 20) {
    return const StunBindingResponse(isSuccess: false);
  }

  final messageClass = parseStunMessageClass(message.first);
  final attrs = decodeStunAttributes(message);
  final txId = Uint8List.fromList(message.sublist(8, 20));

  if (messageClass == StunClass.errorResponse) {
    final errorAttr = attrs[StunAttributeType.errorCode];
    final code = errorAttr != null && errorAttr.length >= 4
        ? (((errorAttr[2] >> 5) & 0x07) * 100) + (errorAttr[3] & 0xFF)
        : null;
    return StunBindingResponse(isSuccess: false, errorCode: code);
  }

  if (messageClass != StunClass.successResponse) {
    return const StunBindingResponse(isSuccess: false);
  }

  final xorAttr = attrs[StunAttributeType.xorMappedAddress];
  final mappedAttr = attrs[StunAttributeType.mappedAddress];
  final mapped = xorAttr != null
      ? decodeXorMappedAddress(xorAttr, txId)
      : mappedAttr != null
      ? decodeMappedAddress(mappedAttr)
      : null;

  return StunBindingResponse(isSuccess: true, mappedAddress: mapped);
}

TransportAddress decodeXorMappedAddress(
  Uint8List value,
  Uint8List transactionId,
) {
  final raw = Uint8List.fromList(value);
  final cookie = StunMagicCookie.value;
  final xoredPort = (((raw[2] << 8) | raw[3]) ^ (cookie >> 16)) & 0xFFFF;
  raw[2] = xoredPort >> 8;
  raw[3] = xoredPort & 0xFF;

  if (raw[1] == 0x01) {
    raw[4] ^= (cookie >> 24) & 0xFF;
    raw[5] ^= (cookie >> 16) & 0xFF;
    raw[6] ^= (cookie >> 8) & 0xFF;
    raw[7] ^= cookie & 0xFF;
    return decodeMappedAddressValue(raw);
  }

  if (raw[1] == 0x02) {
    final mask = xorMappedAddressMask(cookie, transactionId);
    for (var i = 0; i < 16; i++) {
      raw[i + 4] ^= mask[i];
    }
    return decodeMappedAddressValue(raw);
  }

  return decodeMappedAddressValue(raw);
}

TransportAddress decodeMappedAddress(Uint8List value) =>
    decodeMappedAddressValue(value);

/// Кодирует XOR-MAPPED-ADDRESS для тестов (RFC 5389 §15).
Uint8List encodeXorMappedAddress(
  TransportAddress address,
  Uint8List transactionId,
) {
  final raw = encodeMappedAddressValue(address);
  final cookie = StunMagicCookie.value;
  final xoredPort = (((raw[2] << 8) | raw[3]) ^ (cookie >> 16)) & 0xFFFF;
  raw[2] = xoredPort >> 8;
  raw[3] = xoredPort & 0xFF;

  if (raw[1] == 0x01) {
    raw[4] ^= (cookie >> 24) & 0xFF;
    raw[5] ^= (cookie >> 16) & 0xFF;
    raw[6] ^= (cookie >> 8) & 0xFF;
    raw[7] ^= cookie & 0xFF;
  } else if (raw[1] == 0x02) {
    final mask = xorMappedAddressMask(cookie, transactionId);
    for (var i = 0; i < 16; i++) {
      raw[i + 4] ^= mask[i];
    }
  }

  return encodeStunAttribute(StunAttributeType.xorMappedAddress, raw);
}

/// Парсит STUN message class из первого байта типа (RFC 5389).
int parseStunMessageClass(int typeHighByte) =>
    ((typeHighByte & 0x01) << 1) | ((typeHighByte & 0x10) >> 4);

/// Строит минимальный success Binding response для тестов.
Uint8List buildTestBindingSuccessResponse({
  required Uint8List transactionId,
  required TransportAddress mappedAddress,
}) {
  final typeBytes = buildStunMessageType(
    method: StunMethod.binding,
    messageClass: StunClass.successResponse,
  );
  final xorAttr = encodeXorMappedAddress(mappedAddress, transactionId);
  final bodyLength = xorAttr.length;
  return Uint8List.fromList([
    typeBytes.first,
    typeBytes[1],
    bodyLength >> 8,
    bodyLength & 0xFF,
    StunMagicCookie.value >> 24,
    (StunMagicCookie.value >> 16) & 0xFF,
    (StunMagicCookie.value >> 8) & 0xFF,
    StunMagicCookie.value & 0xFF,
    ...transactionId,
    ...xorAttr,
  ]);
}
