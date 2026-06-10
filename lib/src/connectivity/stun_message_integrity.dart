import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:ice/src/connectivity/stun_constants.dart';
import 'package:ice/src/connectivity/stun_crc32.dart';

/// Позиция MESSAGE-INTEGRITY в STUN-сообщении.
final class MessageIntegrityLocation {
  const MessageIntegrityLocation({required this.offset, required this.value});

  final int offset;
  final Uint8List value;
}

/// Ищет MESSAGE-INTEGRITY attribute (RFC 5389 §15.4).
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

/// Проверяет MESSAGE-INTEGRITY short-term credential (§7.3, RFC 5389 §15.4).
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

/// Проверяет FINGERPRINT (RFC 5389 §15.5, §7.3).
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

/// Аутентификация входящего Binding request (§7.2.2, §7.3).
///
/// Password = local agent password (peer signs with receiver's password).
bool verifyIncomingBindingRequestAuth({
  required Uint8List packet,
  required String localPassword,
}) =>
    verifyStunMessageIntegrity(message: packet, password: localPassword) &&
    verifyStunFingerprint(packet);

/// Аутентификация Binding response на клиенте (§7.2.2, §7.2.5).
///
/// Password = peer password (тот же, что в исходящем request).
bool verifyOutgoingBindingResponseAuth({
  required Uint8List packet,
  required String remotePassword,
}) =>
    verifyStunMessageIntegrity(message: packet, password: remotePassword) &&
    verifyStunFingerprint(packet);

/// Нужна ли проверка MI (после получения answer / remote password).
bool shouldVerifyBindingRequestAuth({
  required bool peerAnswerReceived,
  String? remotePassword,
}) => peerAnswerReceived && remotePassword != null && remotePassword.isNotEmpty;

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
