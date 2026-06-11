import 'dart:typed_data';

/// Извлекает STUN transaction ID из wire-пакета.
///
/// RFC 5389
/// [§6](https://datatracker.ietf.org/doc/html/rfc5389#section-6).
///
/// Spec: `docs/spec/sections/7_2_stun_client.md`.
/// Tests: `test/spec/rfc_7_2_stun_client_test.dart`.
Uint8List? extractStunTransactionId(Uint8List message) {
  if (message.length < 20) {
    return null;
  }
  return Uint8List.fromList(message.sublist(8, 20));
}

/// Сравнивает два STUN transaction ID (correlate request/response).
///
/// RFC 8445
/// [§7.2.5](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5)
/// (R1 — transaction ID match).
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
bool stunTransactionIdsEqual(Uint8List? a, Uint8List? b) {
  if (a == null || b == null || a.length != b.length) {
    return false;
  }
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      return false;
    }
  }
  return true;
}
