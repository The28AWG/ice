import 'package:ice/src/types/candidate_type.dart';
import 'package:ice/src/types/foundation.dart';
import 'package:ice/src/types/transport_address.dart';

/// ICE-кандидат (§4).
///
/// RFC 8445 §4 — type, priority, foundation, base, component ID.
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

  bool get isReflexive =>
      type == CandidateType.serverReflexive ||
      type == CandidateType.peerReflexive;

  Candidate copyWith({
    TransportAddress? address,
    CandidateType? type,
    int? priority,
    Foundation? foundation,
    TransportAddress? base,
    int? componentId,
    TransportAddress? relatedAddress,
  }) =>
      Candidate(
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
