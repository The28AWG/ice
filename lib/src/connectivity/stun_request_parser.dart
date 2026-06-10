import 'dart:convert';
import 'dart:typed_data';

import 'package:ice/src/connectivity/stun_attribute_codec.dart';
import 'package:ice/src/connectivity/stun_constants.dart';
import 'package:ice/src/connectivity/stun_response_parser.dart';
import 'package:ice/src/types/ice_role.dart';

/// Распарсенный входящий Binding request (§7.3).
final class ParsedBindingRequest {
  const ParsedBindingRequest({
    required this.transactionId,
    required this.username,
    required this.priority,
    this.requestRole,
    this.tiebreaker,
    this.useCandidate = false,
  });

  final Uint8List transactionId;
  final String username;
  final int priority;
  final IceRole? requestRole;
  final int? tiebreaker;
  final bool useCandidate;
}

/// Парсит STUN Binding request.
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
