import 'dart:typed_data';

import 'package:ice/src/connectivity/stun_server_state.dart';
import 'package:ice/src/nomination/lite_ice_conclusion.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/ice_credentials.dart';
import 'package:ice/src/types/ice_dscp_marking.dart';
import 'package:ice/src/types/ice_implementation.dart';
import 'package:ice/src/types/ice_role.dart';
import 'package:ice/src/types/transport_address.dart';

/// DSCP для Binding response — тот же, что на data (§7.3).
typedef BindingResponseDscpProvider = IceDscpMarking? Function(
  IncomingBindingContext context,
);

/// Контекст входящего Binding request (§7.3).
final class IncomingBindingContext {
  const IncomingBindingContext({
    required this.packet,
    required this.receivedOn,
    required this.sourceAddress,
    required this.mappedAddress,
    required this.streamId,
    required this.localRole,
    required this.tiebreaker,
    required this.localCredentials,
    this.remoteCredentials,
    this.peerAnswerReceived = false,
    this.acceptNomination = true,
    this.viaRelay = false,
    this.relayPeerAddress,
    this.turnWrapperPacket,
    this.implementation = IceImplementation.full,
    this.foundationCounter = 0,
    this.responseDscp,
  });

  final Uint8List packet;
  final TransportAddress receivedOn;
  final TransportAddress sourceAddress;
  final TransportAddress mappedAddress;
  final String streamId;
  final IceRole localRole;
  final int tiebreaker;
  final IceCredentials localCredentials;
  final IceCredentials? remoteCredentials;
  final bool peerAnswerReceived;
  final bool acceptNomination;
  final bool viaRelay;
  final TransportAddress? relayPeerAddress;
  final Uint8List? turnWrapperPacket;
  final IceImplementation implementation;
  final int foundationCounter;
  final IceDscpMarking? responseDscp;
}

/// Результат обработки Binding request на сервере.
final class StunServerBindingOutcome {
  const StunServerBindingOutcome({
    required this.responsePacket,
    required this.state,
    this.newLocalRole,
    this.newTiebreaker,
    this.newRemoteCandidates = const [],
    this.pendingNomination = false,
    this.rejectNomination = false,
    this.cancelledInProgressPairs = const [],
    this.liteConclusion,
  });

  final Uint8List responsePacket;
  final StunServerState state;
  final IceRole? newLocalRole;
  final int? newTiebreaker;
  final List<Candidate> newRemoteCandidates;
  final bool pendingNomination;
  final bool rejectNomination;
  final List<CandidatePair> cancelledInProgressPairs;
  final LiteConclusionOutcome? liteConclusion;
}
