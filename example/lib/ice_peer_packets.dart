import 'dart:convert';
import 'dart:typed_data';

import 'package:ice/ice.dart';
import 'package:ice_example/ice_peer_stun_incoming.dart';
import 'package:ice_example/ice_peer_stun_input.dart';

/// Обработка входящих пакетов (UDP/TCP) для ICE peer.
final class IcePeerPacketHandler {
  const IcePeerPacketHandler({
    required this.checker,
    required this.remoteCredentials,
    required this.onStateChanged,
    required this.onAppData,
    required this.readState,
    required this.rtoTracker,
  });

  final ConnectivityChecker checker;
  final IceCredentials remoteCredentials;
  final void Function(IceAgentState state) onStateChanged;
  final void Function(String text) onAppData;
  final IceAgentState Function() readState;
  final ConnectivityRtoTracker rtoTracker;

  void handle({
    required Uint8List packet,
    required TransportAddress source,
    required TransportAddress receivedOn,
  }) {
    if (isStunDatagram(packet)) {
      _handleStun(packet: packet, source: source, receivedOn: receivedOn);
      return;
    }
    if (!shouldAcceptIncomingDatagram(
      destination: receivedOn,
      localCandidates: readState().localCandidates,
    )) {
      return;
    }
    onAppData(utf8.decode(packet));
  }

  void _handleStun({
    required Uint8List packet,
    required TransportAddress source,
    required TransportAddress receivedOn,
  }) {
    final messageClass = parseStunMessageClass(packet.first);
    if (messageClass == StunClass.request) {
      _applyState(
        applyIncomingBindingRequest(
          IncomingBindingRequestInput(
            state: readState(),
            checker: checker,
            remoteCredentials: remoteCredentials,
            packet: packet,
            source: source,
            receivedOn: receivedOn,
          ),
        ),
      );
      return;
    }
    if (messageClass == StunClass.successResponse ||
        messageClass == StunClass.errorResponse) {
      _applyState(
        applyIncomingBindingResponse(
          IncomingBindingResponseInput(
            state: readState(),
            rtoTracker: rtoTracker,
            remoteCredentials: remoteCredentials,
            packet: packet,
            source: source,
            receivedOn: receivedOn,
          ),
        ),
      );
    }
  }

  void _applyState(IceAgentState? next) {
    if (next != null) {
      onStateChanged(next);
    }
  }
}
