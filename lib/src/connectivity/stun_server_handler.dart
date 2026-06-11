import 'dart:typed_data';

import 'package:ice/src/connectivity/lite_stun_server_handler.dart';
import 'package:ice/src/connectivity/stun_binding_response.dart';
import 'package:ice/src/connectivity/stun_request_parser.dart';
import 'package:ice/src/connectivity/stun_server_binding.dart';
import 'package:ice/src/connectivity/stun_server_incoming_prepare.dart';
import 'package:ice/src/connectivity/stun_server_post_answer.dart';
import 'package:ice/src/connectivity/stun_server_request_validate.dart';
import 'package:ice/src/connectivity/stun_server_role_resolution.dart';
import 'package:ice/src/connectivity/stun_server_state.dart';
import 'package:ice/src/types/ice_implementation.dart';

export 'package:ice/src/connectivity/stun_server_binding.dart';

/// Обрабатывает входящий Binding request (§7.3).
StunServerBindingOutcome? handleIncomingBindingRequest({
  required IncomingBindingContext context,
  required StunServerState state,
}) {
  final prepared = prepareIncomingServerBinding(context: context, state: state);
  if (prepared.error != null) {
    return prepared.error;
  }
  final ready = prepared.ready;
  if (ready == null) {
    return null;
  }

  final responsePacket = buildBindingSuccessResponse(
    BindingSuccessResponse(
      transactionId: ready.parsed.transactionId,
      mappedAddress: ready.addresses.mappedForResponse,
      password: responseSigningPassword(context),
    ),
  );
  final branch = (
    context: context,
    parsed: ready.parsed,
    addresses: ready.addresses,
    responsePacket: responsePacket,
    role: ready.role,
  );

  return tryLiteIncomingBinding(state, branch) ??
      _routeAfterRoleResolution((
        context: context,
        parsed: ready.parsed,
        addresses: ready.addresses,
        state: state,
        responsePacket: responsePacket,
        role: ready.role,
      ));
}

StunServerBindingOutcome _routeAfterRoleResolution(
  ({
    IncomingBindingContext context,
    ParsedBindingRequest parsed,
    ServerBindingAddresses addresses,
    StunServerState state,
    Uint8List responsePacket,
    ServerRoleResolution role,
  })
  work,
) {
  if (work.context.implementation != IceImplementation.full ||
      !work.context.peerAnswerReceived) {
    return StunServerBindingOutcome(
      responsePacket: work.responsePacket,
      state: work.state,
      newLocalRole: work.role.roleChanged ? work.role.role : null,
      newTiebreaker: work.role.roleChanged ? work.role.tiebreaker : null,
    );
  }

  return handleFullPostAnswerBinding(
    FullPostAnswerBindingInput(
      context: work.context,
      peerSource: work.addresses.peerSource,
      state: work.state,
      parsed: work.parsed,
      responsePacket: work.responsePacket,
      localRole: work.role.role,
      tiebreaker: work.role.tiebreaker,
      roleChanged: work.role.roleChanged,
    ),
  );
}
