import 'dart:typed_data';

import 'package:ice/src/connectivity/stun_request_parser.dart';
import 'package:ice/src/connectivity/stun_server_binding.dart';
import 'package:ice/src/connectivity/stun_server_state.dart';
import 'package:ice/src/types/ice_role.dart';
import 'package:ice/src/types/transport_address.dart';

/// Вход post-answer Binding processing (§7.3.1.3–5).
final class FullPostAnswerBindingInput {
  const FullPostAnswerBindingInput({
    required this.context,
    required this.peerSource,
    required this.state,
    required this.parsed,
    required this.responsePacket,
    required this.localRole,
    required this.tiebreaker,
    required this.roleChanged,
  });

  final IncomingBindingContext context;
  final TransportAddress peerSource;
  final StunServerState state;
  final ParsedBindingRequest parsed;
  final Uint8List responsePacket;
  final IceRole localRole;
  final int tiebreaker;
  final bool roleChanged;
}
