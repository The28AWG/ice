import 'package:ice/src/connectivity/stun_attribute_codec.dart';
import 'package:ice/src/connectivity/stun_constants.dart';
import 'package:ice/src/connectivity/stun_request_parser.dart';
import 'package:ice/src/gathering/candidate_priority.dart';
import 'package:ice/src/gathering/priority_config.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/candidate_type.dart';
import 'package:ice/src/types/ice_role.dart';

/// Параметры ICE-атрибутов в Binding request (§7.1).
final class IceBindingAttributes {
  const IceBindingAttributes({
    required this.priority,
    required this.role,
    required this.tiebreaker,
    this.nominate = false,
  });

  final int priority;
  final IceRole role;
  final int tiebreaker;
  final bool nominate;
}

/// Priority для PRIORITY attribute (§7.1.1) — prflx type preference.
int priorityForBindingRequest(
  Candidate local, {
  TypePreferenceDefaults defaults = TypePreferenceDefaults.recommended,
}) {
  if (local.type == CandidateType.peerReflexive) {
    return local.priority;
  }
  final compPart = 256 - local.componentId;
  final withoutComp = local.priority - compPart;
  final typeContribution = defaults.forType(local.type) << 24;
  final localPref = ((withoutComp - typeContribution) >> 8) & 0xFFFF;
  return computeCandidatePriorityForType(
    type: CandidateType.peerReflexive,
    localPreference: localPref,
    componentId: local.componentId,
    defaults: defaults,
  );
}

/// Собирает ICE STUN attributes (§7.1).
List<List<int>> buildIceStunAttributes(IceBindingAttributes attrs) {
  final attributes = <List<int>>[
    encodeUint32Attribute(StunAttributeType.priority, attrs.priority),
  ];

  if (attrs.role == IceRole.controlling) {
    attributes.add(
      encodeUint64Attribute(
        StunAttributeType.iceControlling,
        attrs.tiebreaker,
      ),
    );
    if (attrs.nominate) {
      attributes.add(encodeEmptyAttribute(StunAttributeType.useCandidate));
    }
  } else {
    attributes.add(
      encodeUint64Attribute(
        StunAttributeType.iceControlled,
        attrs.tiebreaker,
      ),
    );
  }

  return attributes;
}

/// Декодирует ICE attrs из Binding request (§7.1, §7.3).
IceBindingAttributes? parseIceBindingAttributes(ParsedBindingRequest request) {
  final role = request.requestRole;
  final tiebreaker = request.tiebreaker;
  if (role == null || tiebreaker == null) {
    return null;
  }
  return IceBindingAttributes(
    priority: request.priority,
    role: role,
    tiebreaker: tiebreaker,
    nominate: request.useCandidate,
  );
}

/// Controlled MUST NOT send USE-CANDIDATE (§7.1.2 R4).
bool isValidIceBindingAttributes(IceBindingAttributes attrs) {
  if (attrs.role == IceRole.controlled && attrs.nominate) {
    return false;
  }
  return true;
}
