import 'dart:convert';
import 'dart:typed_data';

import 'package:ice/src/connectivity/connectivity_binding_request.dart';
import 'package:ice/src/connectivity/stun_attribute_codec.dart';
import 'package:ice/src/connectivity/stun_constants.dart';
import 'package:ice/src/connectivity/stun_credentials.dart';
import 'package:ice/src/connectivity/stun_ice_attributes.dart';

/// ICE + USERNAME атрибуты connectivity Binding request (§7.2.4).
List<List<int>> buildConnectivityBindingAttributes(
  ConnectivityBindingRequest request,
) {
  final username = formCheckUsername(
    localUsernameFragment: request.localCredentials.usernameFragment,
    remoteUsernameFragment: request.remoteCredentials.usernameFragment,
  );
  final iceAttrs = buildIceStunAttributes(
    IceBindingAttributes(
      priority: priorityForBindingRequest(request.pair.local),
      role: request.localRole,
      tiebreaker: request.tiebreaker,
      nominate: request.nominate,
    ),
  );

  return [
    encodeStunAttribute(
      StunAttributeType.username,
      Uint8List.fromList(utf8.encode(username)),
    ),
    ...iceAttrs,
  ];
}
