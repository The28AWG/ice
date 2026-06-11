import 'dart:typed_data';

import 'package:ice/ice.dart';
import 'package:ice_example/ice_peer_bootstrap.dart';
import 'package:ice_example/ice_peer_stun_input.dart';

/// Обрабатывает входящий STUN Binding request (§7.3).
IceAgentState? applyIncomingBindingRequest(IncomingBindingRequestInput input) {
  final result = IceAgent.incoming.handleIncomingBinding(
    state: input.state,
    context: IncomingBindingContext(
      packet: input.packet,
      receivedOn: input.receivedOn,
      sourceAddress: input.source,
      mappedAddress: input.source,
      streamId: demoStreamId,
      localRole: input.state.localRole,
      tiebreaker: input.state.tiebreaker,
      localCredentials: input.state.localCredentials,
      remoteCredentials: input.remoteCredentials,
      peerAnswerReceived: true,
    ),
    checker: input.checker,
  );
  if (result == null) {
    return null;
  }
  input.checker.deps.send(result.responseSend);
  return result.state;
}

/// Коррелирует и применяет STUN Binding response (§7.2.5).
IceAgentState? applyIncomingBindingResponse(
  IncomingBindingResponseInput input,
) {
  final correlated = IceAgent.binding.correlateBindingResponse(
    BindingCorrelationRequest(
      pendingChecks: input.rtoTracker.pendingChecks,
      responsePacket: input.packet,
      responseSource: input.source,
      responseDestination: input.receivedOn,
      remotePassword: input.remoteCredentials.password,
    ),
  );
  if (correlated == null) {
    return null;
  }
  return IceAgent.binding.applyCorrelatedBindingResponse(
    state: input.state,
    input: correlated,
    rtoTracker: input.rtoTracker,
  );
}

bool isStunDatagram(Uint8List packet) {
  if (packet.length < 8) {
    return false;
  }
  return packet[4] == 0x21 &&
      packet[5] == 0x12 &&
      packet[6] == 0xA4 &&
      packet[7] == 0x42;
}
