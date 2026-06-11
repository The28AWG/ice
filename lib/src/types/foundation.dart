import 'package:ice/src/errors/ice_exception.dart';

/// Foundation кандидата — до 32 символов (§5.1.1.3, §5.3).
///
/// RFC 8445
/// [§4](https://datatracker.ietf.org/doc/html/rfc8445#section-4),
/// [§5.3](https://datatracker.ietf.org/doc/html/rfc8445#section-5.3).
///
/// Spec: `docs/spec/sections/4_terminology.md`.
/// Tests: `test/unit/rfc_4_terminology_types_test.dart`.
final class Foundation {
  const Foundation(this.value);

  /// Создаёт [Foundation] с проверкой длины.
  factory Foundation.create(String value) {
    if (value.isEmpty || value.length > maxLength) {
      throw InvalidIceParametersException(
        'Foundation must be 1..$maxLength characters, got ${value.length}',
      );
    }
    return Foundation(value);
  }

  final String value;

  static const maxLength = 32;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Foundation && value == other.value;

  /// Хеш по строковому значению foundation.
  @override
  int get hashCode => value.hashCode;

  /// Строковое значение foundation.
  @override
  String toString() => value;
}
