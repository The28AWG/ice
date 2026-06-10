import 'dart:typed_data';

/// Извлекает STUN transaction ID из пакета (RFC 5389 §6).
Uint8List? extractStunTransactionId(Uint8List message) {
  if (message.length < 20) {
    return null;
  }
  return Uint8List.fromList(message.sublist(8, 20));
}

/// Сравнивает transaction ID (§7.2.5 R1).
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
