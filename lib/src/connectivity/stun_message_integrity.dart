import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:ice/src/connectivity/stun_constants.dart';
import 'package:ice/src/connectivity/stun_crc32.dart';

/// Позиция MESSAGE-INTEGRITY attribute в STUN-сообщении.
///
/// RFC 5389
/// [§15.4](https://datatracker.ietf.org/doc/html/rfc5389#section-15.4).
final class MessageIntegrityLocation {
  /// Создаёт позицию MESSAGE-INTEGRITY в wire-пакете.
  const MessageIntegrityLocation({required this.offset, required this.value});

  /// Смещение attribute TLV в сообщении.
  final int offset;

  /// 20-byte HMAC-SHA1 value.
  final Uint8List value;
}

/// Ищет MESSAGE-INTEGRITY attribute в STUN-сообщении.
///
/// RFC 5389
/// [§15.4](https://datatracker.ietf.org/doc/html/rfc5389#section-15.4).
///
/// Spec: `docs/spec/sections/7_3_stun_server.md`.
/// Tests: `test/spec/rfc_7_3_stun_server_test.dart`.
MessageIntegrityLocation? findMessageIntegrityAttribute(Uint8List message) {
  var offset = 20;
  while (offset + 4 <= message.length) {
    final type = (message[offset] << 8) | message[offset + 1];
    final length = (message[offset + 2] << 8) | message[offset + 3];
    if (type == StunAttributeType.messageIntegrity) {
      if (length != 20) {
        return null;
      }
      final valueStart = offset + 4;
      if (valueStart + 20 > message.length) {
        return null;
      }
      return MessageIntegrityLocation(
        offset: offset,
        value: Uint8List.fromList(message.sublist(valueStart, valueStart + 20)),
      );
    }
    final padded = (length + 3) & ~3;
    offset += padded + 4;
  }
  return null;
}

/// Проверяет MESSAGE-INTEGRITY short-term credential.
///
/// RFC 5389
/// [§15.4](https://datatracker.ietf.org/doc/html/rfc5389#section-15.4);
/// RFC 8445
/// [§7.3](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3).
///
/// Spec: `docs/spec/sections/7_3_stun_server.md`.
/// Tests: `test/spec/rfc_7_3_stun_server_test.dart`.
bool verifyStunMessageIntegrity({
  required Uint8List message,
  required String password,
}) {
  final location = findMessageIntegrityAttribute(message);
  if (location == null) {
    return false;
  }

  final end = location.offset + 4 + 20;
  final buffer = Uint8List.fromList(message.sublist(0, end));
  final bodyLength = end - 20;
  buffer[2] = (bodyLength >> 8) & 0xFF;
  buffer[3] = bodyLength & 0xFF;
  for (var i = end - 20; i < end; i++) {
    buffer[i] = 0;
  }

  final expected = computeStunMessageIntegrity(buffer, utf8.encode(password));
  return _bytesEqual(expected, location.value);
}

/// Проверяет FINGERPRINT attribute.
///
/// RFC 5389
/// [§15.5](https://datatracker.ietf.org/doc/html/rfc5389#section-15.5);
/// RFC 8445
/// [§7.3](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3).
///
/// Spec: `docs/spec/sections/7_3_stun_server.md`.
/// Tests: `test/spec/rfc_7_3_stun_server_test.dart`.
bool verifyStunFingerprint(Uint8List message) {
  var offset = 20;
  int? fingerprintOffset;
  Uint8List? fingerprintValue;

  while (offset + 4 <= message.length) {
    final type = (message[offset] << 8) | message[offset + 1];
    final length = (message[offset + 2] << 8) | message[offset + 3];
    if (type == StunAttributeType.fingerprint) {
      fingerprintOffset = offset;
      fingerprintValue = Uint8List.fromList(
        message.sublist(offset + 4, offset + 4 + length),
      );
    }
    final padded = (length + 3) & ~3;
    offset += padded + 4;
  }

  if (fingerprintOffset == null ||
      fingerprintValue == null ||
      fingerprintValue.length != 4) {
    return false;
  }

  final buffer = Uint8List.fromList(message.sublist(0, fingerprintOffset));
  final bodyLength = fingerprintOffset - 20;
  buffer[2] = (bodyLength >> 8) & 0xFF;
  buffer[3] = bodyLength & 0xFF;

  final computed = stunCrc32(buffer) ^ StunFingerprintXor.value;
  final received =
      (fingerprintValue.first << 24) |
      (fingerprintValue[1] << 16) |
      (fingerprintValue[2] << 8) |
      fingerprintValue[3];
  return computed == received;
}

/// Аутентифицирует входящий Binding request на STUN server.
///
/// Password = local agent password (peer signs with receiver's password).
///
/// RFC 8445
/// [§7.2.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.2),
/// [§7.3](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3).
///
/// Spec: `docs/spec/sections/7_3_stun_server.md`.
/// Tests: `test/spec/rfc_7_3_stun_server_test.dart`.
bool verifyIncomingBindingRequestAuth({
  required Uint8List packet,
  required String localPassword,
}) =>
    verifyStunMessageIntegrity(message: packet, password: localPassword) &&
    verifyStunFingerprint(packet);

/// Аутентифицирует Binding response на STUN client.
///
/// Password = peer password (тот же, что в исходящем request).
///
/// RFC 8445
/// [§7.2.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.2),
/// [§7.2.5](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5).
///
/// Spec: `docs/spec/sections/7_2_stun_client.md`.
/// Tests: `test/spec/rfc_7_2_stun_client_test.dart`.
bool verifyOutgoingBindingResponseAuth({
  required Uint8List packet,
  required String remotePassword,
}) =>
    verifyStunMessageIntegrity(message: packet, password: remotePassword) &&
    verifyStunFingerprint(packet);

/// Нужна ли проверка MESSAGE-INTEGRITY после получения answer.
///
/// RFC 8445
/// [§7.2.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.2).
///
/// Tests: `test/spec/rfc_7_2_stun_client_test.dart`.
bool shouldVerifyBindingRequestAuth({
  required bool peerAnswerReceived,
  String? remotePassword,
}) => peerAnswerReceived && remotePassword != null && remotePassword.isNotEmpty;

/// Вычисляет MESSAGE-INTEGRITY HMAC-SHA1.
///
/// RFC 5389
/// [§15.4](https://datatracker.ietf.org/doc/html/rfc5389#section-15.4).
///
/// Tests: `test/spec/rfc_7_3_stun_server_test.dart`.
Uint8List computeStunMessageIntegrity(List<int> message, List<int> key) {
  final hmac = Hmac(sha1, key);
  return Uint8List.fromList(hmac.convert(message).bytes);
}

bool _bytesEqual(Uint8List a, Uint8List b) {
  if (a.length != b.length) {
    return false;
  }
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      return false;
    }
  }
  return true;
}
