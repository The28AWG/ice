import 'dart:math';

/// Генерирует 64-bit tiebreaker (§6.1.1, §7.1.3).
int generateTiebreaker({Random? random}) {
  final secure = random ?? Random.secure();
  var value = 0;
  for (var i = 0; i < 8; i++) {
    value = (value << 8) | secure.nextInt(256);
  }
  return value;
}

/// Сравнивает tiebreaker как unsigned 64-bit (§7.2.5.1).
int compareIceTiebreakers(int a, int b) {
  const signBit = 0x8000000000000000;
  return (a ^ signBit).compareTo(b ^ signBit);
}
