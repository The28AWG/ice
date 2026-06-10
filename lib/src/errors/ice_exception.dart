/// RFC 8445 — протокольные ошибки ICE.
sealed class IceException implements Exception {
  const IceException(this.message, {this.rfcSection});

  final String message;
  final String? rfcSection;

  @override
  String toString() {
    final section = rfcSection;
    if (section == null) {
      return 'IceException: $message';
    }
    return 'IceException (RFC 8445 $section): $message';
  }
}

/// Нарушение диапазона приоритета кандидата (§5.1.2.1).
final class InvalidPriorityException extends IceException {
  const InvalidPriorityException(super.message)
      : super(rfcSection: '§5.1.2.1');
}

/// Некорректные ICE credentials или параметры обмена (§5.3).
final class InvalidIceParametersException extends IceException {
  const InvalidIceParametersException(super.message)
      : super(rfcSection: '§5.3');
}

/// Peer не поддерживает ICE — lite verify failed (§6.2).
final class PeerIceUnsupportedException extends IceException {
  const PeerIceUnsupportedException(super.message)
      : super(rfcSection: '§6.2');
}
