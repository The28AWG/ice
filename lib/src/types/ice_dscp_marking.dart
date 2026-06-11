/// DSCP code point 0–63 для STUN/data (§7.2.3, RFC 2475).
///
/// RFC 8445
/// [§7.2.3](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.3).
///
/// Spec: `docs/spec/sections/7_2_stun_client.md`.
/// Tests: `test/spec/rfc_7_2_stun_client_test.dart`.
final class IceDscpMarking {
  const IceDscpMarking._(this.codePoint);

  final int codePoint;

  /// Создаёт маркировку или `null` при значении вне 0–63.
  static IceDscpMarking? tryCreate(int value) {
    if (value < 0 || value > 63) {
      return null;
    }
    return IceDscpMarking._(value);
  }

  @override
  bool operator ==(Object other) =>
      other is IceDscpMarking && other.codePoint == codePoint;

  /// Хеш по DSCP code point.
  @override
  int get hashCode => codePoint.hashCode;
}
