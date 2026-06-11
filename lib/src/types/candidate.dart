import 'package:ice/src/types/candidate_type.dart';
import 'package:ice/src/types/foundation.dart';
import 'package:ice/src/types/transport_address.dart';

/// ICE-кандидат: адрес транспорта и метаданные для чеклиста.
///
/// RFC 8445 [§4](https://datatracker.ietf.org/doc/html/rfc8445#section-4)
/// (terminology). Spec: `docs/spec/sections/4_terminology.md`.
/// Tests: `test/spec/rfc_4_terminology_test.dart`.
///
/// ```dart
/// const candidate = Candidate(
///   address: TransportAddress(host: '192.0.2.1', port: 9_000),
///   type: CandidateType.host,
///   priority: 2_130_706_431,
///   foundation: Foundation('1'),
///   base: TransportAddress(host: '192.0.2.1', port: 9_000),
///   componentId: 1,
/// );
/// ```
final class Candidate {
  const Candidate({
    required this.address,
    required this.type,
    required this.priority,
    required this.foundation,
    required this.base,
    required this.componentId,
    this.relatedAddress,
  });

  final TransportAddress address;
  final CandidateType type;
  final int priority;
  final Foundation foundation;
  final TransportAddress base;
  final int componentId;
  final TransportAddress? relatedAddress;

  /// Кандидат srflx или prflx (§4).
  bool get isReflexive =>
      type == CandidateType.serverReflexive ||
      type == CandidateType.peerReflexive;

  /// Копия с переопределёнными полями.
  Candidate copyWith({
    TransportAddress? address,
    CandidateType? type,
    int? priority,
    Foundation? foundation,
    TransportAddress? base,
    int? componentId,
    TransportAddress? relatedAddress,
  }) => Candidate(
    address: address ?? this.address,
    type: type ?? this.type,
    priority: priority ?? this.priority,
    foundation: foundation ?? this.foundation,
    base: base ?? this.base,
    componentId: componentId ?? this.componentId,
    relatedAddress: relatedAddress ?? this.relatedAddress,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Candidate &&
          address == other.address &&
          type == other.type &&
          priority == other.priority &&
          foundation == other.foundation &&
          base == other.base &&
          componentId == other.componentId &&
          relatedAddress == other.relatedAddress;

  /// Хеш по полям кандидата.
  @override
  int get hashCode => Object.hash(
    address,
    type,
    priority,
    foundation,
    base,
    componentId,
    relatedAddress,
  );
}
