/// DSCP code point 0–63 для STUN/data (§7.2.3, RFC 2475).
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

  @override
  int get hashCode => codePoint.hashCode;
}
