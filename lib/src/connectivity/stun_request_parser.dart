import 'dart:convert';
import 'dart:typed_data';

import 'package:ice/src/connectivity/stun_attribute_codec.dart';
import 'package:ice/src/connectivity/stun_constants.dart';
import 'package:ice/src/connectivity/stun_response_parser.dart';
import 'package:ice/src/types/ice_role.dart';

/// Распарсенный входящий STUN Binding request.
///
/// RFC 8445
/// [§7.3](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3);
/// RFC 8445
/// [§16](https://datatracker.ietf.org/doc/html/rfc8445#section-16)
/// (ICE attributes).
final class ParsedBindingRequest {
  /// Создаёт результат парсинга Binding request.
  const ParsedBindingRequest({
    required this.transactionId,
    required this.username,
    required this.priority,
    this.requestRole,
    this.tiebreaker,
    this.useCandidate = false,
  });

  /// STUN transaction ID (12 bytes).
  final Uint8List transactionId;

  /// USERNAME attribute value.
  final String username;

  /// PRIORITY attribute value.
  final int priority;

  /// ICE-CONTROLLING / ICE-CONTROLLED role из request.
  final IceRole? requestRole;

  /// Tiebreaker из ICE role attribute.
  final int? tiebreaker;

  /// USE-CANDIDATE flag present.
  final bool useCandidate;
}

/// Парсит STUN Binding request с ICE attributes.
///
/// RFC 5389
/// [§6](https://datatracker.ietf.org/doc/html/rfc5389#section-6);
/// RFC 8445
/// [§7.3](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3).
///
/// Spec: `docs/spec/sections/7_3_stun_server.md`.
/// Tests: `test/spec/rfc_7_3_stun_server_test.dart`.
ParsedBindingRequest? parseStunBindingRequest(Uint8List message) {
  if (message.length < 20) {
    return null;
  }
  final messageClass = parseStunMessageClass(message.first);
  if (messageClass != StunClass.request) {
    return null;
  }

  final attrs = decodeStunAttributes(message);
  final usernameAttr = attrs[StunAttributeType.username];
  if (usernameAttr == null) {
    return null;
  }

  final priorityAttr = attrs[StunAttributeType.priority];
  final priority = priorityAttr != null ? decodeUint32(priorityAttr) : 0;
  final (requestRole, tiebreaker) = _parseBindingIceRole(attrs);

  return ParsedBindingRequest(
    transactionId: Uint8List.fromList(message.sublist(8, 20)),
    username: utf8.decode(usernameAttr),
    priority: priority,
    requestRole: requestRole,
    tiebreaker: tiebreaker,
    useCandidate: attrs.containsKey(StunAttributeType.useCandidate),
  );
}

(IceRole?, int?) _parseBindingIceRole(Map<int, Uint8List> attrs) {
  final controlling = attrs[StunAttributeType.iceControlling];
  if (controlling != null) {
    return (IceRole.controlling, decodeUint64(controlling));
  }
  final controlled = attrs[StunAttributeType.iceControlled];
  if (controlled != null) {
    return (IceRole.controlled, decodeUint64(controlled));
  }
  return (null, null);
}
