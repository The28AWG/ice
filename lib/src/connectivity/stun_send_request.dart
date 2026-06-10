import 'dart:typed_data';

import 'package:ice/src/types/ice_dscp_marking.dart';
import 'package:ice/src/types/transport_address.dart';

/// Исходящий STUN-пакет с опциональным DSCP (§7.2.3).
final class StunSendRequest {
  const StunSendRequest({
    required this.packet,
    required this.from,
    required this.to,
    this.dscp,
  });

  final Uint8List packet;
  final TransportAddress from;
  final TransportAddress to;
  final IceDscpMarking? dscp;
}
