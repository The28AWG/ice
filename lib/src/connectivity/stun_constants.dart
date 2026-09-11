/// STUN wire-format и ICE attribute константы.
///
/// RFC 5389 (STUN) и RFC 8445
/// [§16](https://datatracker.ietf.org/doc/html/rfc8445#section-16)
/// (ICE attributes).
///
/// Spec: `docs/spec/sections/16_stun_attributes.md`.
/// Tests: `test/spec/rfc_16_stun_attributes_test.dart`.
library;

/// STUN method codes.
///
/// RFC 5389
/// [§6](https://datatracker.ietf.org/doc/html/rfc5389#section-6);
/// RFC 8656
/// [§17](https://datatracker.ietf.org/doc/html/rfc8656#section-17)
/// (TURN methods).
abstract final class StunMethod {
  /// Binding method (0x001).
  static const binding = 0x001;

  /// Allocate method (0x003, TURN).
  static const allocate = 0x003;

  /// Refresh method (0x004, TURN).
  static const refresh = 0x004;
}

/// STUN message class (request / indication / success / error).
///
/// RFC 5389
/// [§6](https://datatracker.ietf.org/doc/html/rfc5389#section-6).
abstract final class StunClass {
  /// Request class.
  static const request = 0;

  /// Indication class.
  static const indication = 1;

  /// Success response class.
  static const successResponse = 2;

  /// Error response class.
  static const errorResponse = 3;
}

/// Кодирует STUN message type из method и message class.
///
/// RFC 5389
/// [§6](https://datatracker.ietf.org/doc/html/rfc5389#section-6).
///
/// Tests: `test/spec/rfc_16_stun_attributes_test.dart`.
List<int> buildStunMessageType({
  required int method,
  required int messageClass,
}) {
  final byte0 = switch (messageClass) {
    StunClass.request => 0x00,
    StunClass.indication => 0x10,
    StunClass.successResponse => 0x01,
    StunClass.errorResponse => 0x11,
    _ => 0x00,
  };
  return [byte0 | ((method >> 8) & 0x3F), method & 0xFF];
}

/// STUN attribute type codes (base STUN + ICE extensions).
///
/// RFC 5389
/// [§15](https://datatracker.ietf.org/doc/html/rfc5389#section-15);
/// RFC 8445
/// [§16](https://datatracker.ietf.org/doc/html/rfc8445#section-16).
abstract final class StunAttributeType {
  /// MAPPED-ADDRESS (0x0001).
  static const mappedAddress = 0x0001;

  /// LIFETIME (0x000d, TURN).
  static const lifetime = 0x000d;

  /// USERNAME (0x0006).
  static const username = 0x0006;

  /// MESSAGE-INTEGRITY (0x0008).
  static const messageIntegrity = 0x0008;

  /// ERROR-CODE (0x0009).
  static const errorCode = 0x0009;

  /// XOR-MAPPED-ADDRESS (0x0020).
  static const xorMappedAddress = 0x0020;

  /// XOR-PEER-ADDRESS (0x0012, TURN).
  static const xorPeerAddress = 0x0012;

  /// PRIORITY (0x0024, ICE).
  static const priority = 0x0024;

  /// USE-CANDIDATE (0x0025, ICE).
  static const useCandidate = 0x0025;

  /// FINGERPRINT (0x8028).
  static const fingerprint = 0x8028;

  /// ICE-CONTROLLED (0x8029).
  static const iceControlled = 0x8029;

  /// ICE-CONTROLLING (0x802A).
  static const iceControlling = 0x802A;
}

/// STUN magic cookie для transaction ID.
///
/// RFC 5389
/// [§6](https://datatracker.ietf.org/doc/html/rfc5389#section-6).
abstract final class StunMagicCookie {
  /// Magic cookie value (0x2112A442).
  static const value = 0x2112A442;
}

/// STUN error codes, используемые ICE.
///
/// RFC 5389
/// [§15.6](https://datatracker.ietf.org/doc/html/rfc5389#section-15.6).
abstract final class StunErrorCode {
  /// Role Conflict (487).
  static const roleConflict = 487;
}

/// XOR constant для STUN FINGERPRINT attribute.
///
/// RFC 5389
/// [§15.5](https://datatracker.ietf.org/doc/html/rfc5389#section-15.5).
abstract final class StunFingerprintXor {
  /// FINGERPRINT XOR value (ASCII "STUN").
  static const value = 0x5354554e;
}
