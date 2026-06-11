/// Информация об ICE mismatch (§5.4).
///
/// Детекция — ответственность ICE usage layer (SDP, SIP и т.д.).
/// Библиотека не парсит signaling.
///
/// RFC 8445
/// [§5.4](https://datatracker.ietf.org/doc/html/rfc8445#section-5.4).
///
/// Spec: `docs/spec/sections/5_4_ice_mismatch.md`.
/// Tests: `test/spec/rfc_5_4_ice_mismatch_test.dart`.
final class IceMismatchInfo {
  const IceMismatchInfo({required this.detected, this.reason});

  final bool detected;
  final String? reason;
}

/// Callback при обнаружении mismatch usage layer (§5.4).
///
/// RFC 8445
/// [§5.4](https://datatracker.ietf.org/doc/html/rfc8445#section-5.4).
///
/// Tests: `test/spec/rfc_5_4_ice_mismatch_test.dart`.
typedef IceMismatchHandler = void Function(IceMismatchInfo info);

/// Уведомляет handler о mismatch (§5.4).
///
/// RFC 8445
/// [§5.4](https://datatracker.ietf.org/doc/html/rfc8445#section-5.4).
///
/// Tests: `test/spec/rfc_5_4_ice_mismatch_test.dart`.
void dispatchIceMismatch(IceMismatchHandler handler, {String? reason}) {
  handler(IceMismatchInfo(detected: true, reason: reason));
}

/// Константа: peer не сообщил об ICE mismatch (§5.4).
///
/// Tests: `test/spec/rfc_5_4_ice_mismatch_test.dart`.
const iceMismatchAbsent = IceMismatchInfo(detected: false);
