import 'dart:math';

/// Генерирует 64-bit tiebreaker (§6.1.1, §7.1.3).
///
/// RFC 8445
/// [§6.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.1),
/// [§7.1.3](https://datatracker.ietf.org/doc/html/rfc8445#section-7.1.3).
///
/// Spec: `docs/spec/sections/6_1_1_role.md`.
/// Tests: `test/spec/rfc_6_1_1_role_test.dart`.
int generateTiebreaker({Random? random}) {
  final secure = random ?? Random.secure();
  var value = 0;
  for (var i = 0; i < 8; i++) {
    value = (value << 8) | secure.nextInt(256);
  }
  return value;
}

/// Сравнивает tiebreaker как unsigned 64-bit (§7.2.5.1).
///
/// RFC 8445
/// [§7.2.5.1](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.1).
///
/// Tests: `test/spec/rfc_7_2_5_1_role_conflict_test.dart`.
int compareIceTiebreakers(int a, int b) {
  const signBit = 0x8000000000000000;
  return (a ^ signBit).compareTo(b ^ signBit);
}
