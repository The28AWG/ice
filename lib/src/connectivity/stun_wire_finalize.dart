import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:ice/src/connectivity/stun_attribute_codec.dart';
import 'package:ice/src/connectivity/stun_constants.dart';
import 'package:ice/src/connectivity/stun_crc32.dart';

/// Завершает STUN request: MESSAGE-INTEGRITY + FINGERPRINT (§7.2).
Uint8List finalizeStunWithIntegrityAndFingerprint({
  required Uint8List withIntegrityPlaceholder,
  required List<int> integrityKey,
}) {
  final withIntegrity = Uint8List.fromList(withIntegrityPlaceholder);
  withIntegrity.setRange(
    withIntegrity.length - 20,
    withIntegrity.length,
    _computeMessageIntegrity(withIntegrity, integrityKey),
  );
  return _appendFingerprint(withIntegrity);
}

/// Завершает STUN response: длина до MI, MESSAGE-INTEGRITY + FINGERPRINT (§7.3).
Uint8List finalizeStunResponseWithIntegrityAndFingerprint({
  required Uint8List withIntegrityPlaceholder,
  required List<int> integrityKey,
}) {
  final integrityBodyLength = withIntegrityPlaceholder.length - 20;
  withIntegrityPlaceholder[2] = (integrityBodyLength >> 8) & 0xFF;
  withIntegrityPlaceholder[3] = integrityBodyLength & 0xFF;

  final withIntegrity = Uint8List.fromList(withIntegrityPlaceholder);
  withIntegrity.setRange(
    withIntegrity.length - 20,
    withIntegrity.length,
    _computeMessageIntegrity(withIntegrity, integrityKey),
  );
  return _appendFingerprint(withIntegrity);
}

Uint8List _appendFingerprint(Uint8List withIntegrity) {
  final crc = stunCrc32(withIntegrity) ^ StunFingerprintXor.value;
  final fingerprintBytes = Uint8List(4)
    ..[0] = (crc >> 24) & 0xFF
    ..[1] = (crc >> 16) & 0xFF
    ..[2] = (crc >> 8) & 0xFF
    ..[3] = crc & 0xFF;
  final fingerprintAttr = encodeStunAttribute(
    StunAttributeType.fingerprint,
    fingerprintBytes,
  );

  final message = Uint8List.fromList([...withIntegrity, ...fingerprintAttr]);
  final bodyLength = message.length - 20;
  message[2] = bodyLength >> 8;
  message[3] = bodyLength & 0xFF;
  return message;
}

Uint8List _computeMessageIntegrity(List<int> message, List<int> key) {
  final hmac = Hmac(sha1, key);
  return Uint8List.fromList(hmac.convert(message).bytes);
}
