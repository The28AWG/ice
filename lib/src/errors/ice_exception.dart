/// Базовый тип протокольных ошибок ICE.
///
/// Подтипы соответствуют категориям RFC 8445; [rfcSection] указывает раздел.
///
/// RFC 8445
/// [§4](https://datatracker.ietf.org/doc/html/rfc8445#section-4).
///
/// Tests: `test/unit/rfc_4_terminology_types_test.dart`,
/// `test/spec/rfc_5_1_2_1_priority_formula_test.dart`.
sealed class IceException implements Exception {
  const IceException(this.message, {this.rfcSection});

  final String message;
  final String? rfcSection;

  /// Сообщение об ошибке с опциональной ссылкой на раздел RFC.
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
///
/// RFC 8445
/// [§5.1.2.1](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.2.1).
///
/// Tests: `test/spec/rfc_5_1_2_1_priority_formula_test.dart`.
final class InvalidPriorityException extends IceException {
  const InvalidPriorityException(super.message) : super(rfcSection: '§5.1.2.1');
}

/// Некорректные ICE credentials или параметры обмена (§5.3).
///
/// RFC 8445
/// [§5.3](https://datatracker.ietf.org/doc/html/rfc8445#section-5.3).
///
/// Tests: `test/unit/rfc_4_terminology_types_test.dart`,
/// `test/spec/rfc_5_3_candidate_exchange_test.dart`.
final class InvalidIceParametersException extends IceException {
  const InvalidIceParametersException(super.message)
    : super(rfcSection: '§5.3');
}

/// Peer не поддерживает ICE — lite verify failed (§6.2).
///
/// RFC 8445
/// [§6.2](https://datatracker.ietf.org/doc/html/rfc8445#section-6.2).
///
/// Tests: `test/spec/rfc_6_2_lite_processing_test.dart`.
final class PeerIceUnsupportedException extends IceException {
  const PeerIceUnsupportedException(super.message) : super(rfcSection: '§6.2');
}
