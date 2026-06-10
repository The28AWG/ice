/// STUN / ICE константы (RFC 5389, RFC 8445 §16).
library;

abstract final class StunMethod {
  static const binding = 0x001;
  static const refresh = 0x003;
}

abstract final class StunClass {
  static const request = 0;
  static const indication = 1;
  static const successResponse = 2;
  static const errorResponse = 3;
}

/// Кодирует STUN message type (RFC 5389).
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

abstract final class StunAttributeType {
  static const mappedAddress = 0x0001;
  static const lifetime = 0x000d;
  static const username = 0x0006;
  static const messageIntegrity = 0x0008;
  static const errorCode = 0x0009;
  static const xorMappedAddress = 0x0020;
  static const xorPeerAddress = 0x0012;
  static const priority = 0x0024;
  static const useCandidate = 0x0025;
  static const fingerprint = 0x8028;
  static const iceControlled = 0x8029;
  static const iceControlling = 0x802A;
}

abstract final class StunMagicCookie {
  static const value = 0x2112A442;
}

abstract final class StunErrorCode {
  static const roleConflict = 487;
}

abstract final class StunFingerprintXor {
  static const value = 0x5354554e;
}
