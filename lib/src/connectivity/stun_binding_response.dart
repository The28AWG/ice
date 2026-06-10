import 'dart:convert';
import 'dart:typed_data';

import 'package:ice/src/connectivity/stun_attribute_codec.dart';
import 'package:ice/src/connectivity/stun_constants.dart';
import 'package:ice/src/connectivity/stun_response_parser.dart';
import 'package:ice/src/connectivity/stun_wire_finalize.dart';
import 'package:ice/src/types/transport_address.dart';

/// Параметры success Binding response (§7.3).
final class BindingSuccessResponse {
  const BindingSuccessResponse({
    required this.transactionId,
    required this.mappedAddress,
    required this.password,
  });

  final Uint8List transactionId;
  final TransportAddress mappedAddress;
  final String password;
}

/// Параметры error Binding response (§7.3.1.1, §7.3.1.5).
final class BindingErrorResponse {
  const BindingErrorResponse({
    required this.transactionId,
    required this.errorCode,
    required this.password,
    this.reason = 'ICE Error',
  });

  final Uint8List transactionId;
  final int errorCode;
  final String password;
  final String reason;
}

/// Строит success Binding response с XOR-MAPPED-ADDRESS (§7.3).
Uint8List buildBindingSuccessResponse(BindingSuccessResponse params) {
  final xorAttr = encodeXorMappedAddress(
    params.mappedAddress,
    params.transactionId,
  );
  return _buildResponse(
    messageClass: StunClass.successResponse,
    transactionId: params.transactionId,
    attributes: [xorAttr],
    password: params.password,
  );
}

/// Строит error Binding response (§7.3.1.1).
Uint8List buildBindingErrorResponse(BindingErrorResponse params) {
  final errorAttr = encodeStunAttribute(
    StunAttributeType.errorCode,
    _encodeErrorCode(params.errorCode, params.reason),
  );
  return _buildResponse(
    messageClass: StunClass.errorResponse,
    transactionId: params.transactionId,
    attributes: [errorAttr],
    password: params.password,
  );
}

Uint8List _buildResponse({
  required int messageClass,
  required Uint8List transactionId,
  required List<List<int>> attributes,
  required String password,
}) {
  final builder = BytesBuilder()
    ..add(
      buildStunMessageType(
        method: StunMethod.binding,
        messageClass: messageClass,
      ),
    )
    ..addByte(0)
    ..addByte(0)
    ..addByte(StunMagicCookie.value >> 24)
    ..addByte((StunMagicCookie.value >> 16) & 0xFF)
    ..addByte((StunMagicCookie.value >> 8) & 0xFF)
    ..addByte(StunMagicCookie.value & 0xFF)
    ..add(transactionId);

  for (final attribute in attributes) {
    builder.add(attribute);
  }
  builder.add(
    encodeStunAttribute(
      StunAttributeType.messageIntegrity,
      Uint8List(20),
    ),
  );

  return finalizeStunResponseWithIntegrityAndFingerprint(
    withIntegrityPlaceholder: builder.toBytes(),
    integrityKey: utf8.encode(password),
  );
}

Uint8List _encodeErrorCode(int code, String reason) {
  final classDigit = code ~/ 100;
  final number = code % 100;
  final reasonBytes = utf8.encode(reason);
  final value = BytesBuilder()
    ..addByte(0)
    ..addByte(0)
    ..addByte((classDigit & 0x07) << 5)
    ..addByte(number)
    ..add(reasonBytes);
  return value.toBytes();
}

