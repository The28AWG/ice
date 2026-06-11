import 'dart:typed_data';

import 'package:ice/src/connectivity/stun_send_request.dart';
import 'package:ice/src/types/ice_dscp_marking.dart';
import 'package:ice/src/types/transport_address.dart';

/// Строит исходящий Binding response с опциональным DSCP.
///
/// RFC 8445
/// [§7.3](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3).
///
/// Spec: `docs/spec/sections/7_3_stun_server.md`.
/// Tests: `test/spec/rfc_7_3_stun_server_test.dart`.
StunSendRequest buildBindingResponseSendRequest({
  required Uint8List packet,
  required TransportAddress from,
  required TransportAddress to,
  IceDscpMarking? dscp,
}) => StunSendRequest(packet: packet, from: from, to: to, dscp: dscp);
