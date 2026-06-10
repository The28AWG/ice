import 'dart:typed_data';

import 'package:ice/src/connectivity/stun_send_request.dart';
import 'package:ice/src/types/ice_dscp_marking.dart';
import 'package:ice/src/types/transport_address.dart';

/// Исходящий Binding response с опциональным DSCP (§7.3).
StunSendRequest buildBindingResponseSendRequest({
  required Uint8List packet,
  required TransportAddress from,
  required TransportAddress to,
  IceDscpMarking? dscp,
}) =>
    StunSendRequest(
      packet: packet,
      from: from,
      to: to,
      dscp: dscp,
    );
