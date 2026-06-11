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

/// DSCP для Binding response — тот же, что на data channel.
///
/// RFC 8445
/// [§7.3](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3).
typedef BindingResponseDscpProvider =
    IceDscpMarking? Function(IncomingBindingContext context);

/// Контекст входящего STUN Binding request на ICE server.
///
/// RFC 8445
/// [§7.3](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3).
///
/// Spec: `docs/spec/sections/7_3_stun_server.md`.
final class IncomingBindingContext {
  /// Создаёт контекст обработки входящего Binding request.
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

  /// Исходный STUN wire-пакет.
  final Uint8List packet;

  /// Локальный transport address, на который пришёл request.
  final TransportAddress receivedOn;

  /// Source address отправителя (UDP/TCP).
  final TransportAddress sourceAddress;

  /// XOR-MAPPED-ADDRESS для response.
  final TransportAddress mappedAddress;

  /// Media stream ID.
  final String streamId;

  /// Локальная ICE role.
  final IceRole localRole;

  /// Локальный tiebreaker.
  final int tiebreaker;

  /// Локальные ICE credentials.
  final IceCredentials localCredentials;

  /// Remote ICE credentials (после answer).
  final IceCredentials? remoteCredentials;

  /// Peer answer получен (включает MI verification).
  final bool peerAnswerReceived;

  /// Controlled agent принимает nomination.
  final bool acceptNomination;

  /// Request пришёл через relayed candidate.
  final bool viaRelay;

  /// Peer address из TURN ChannelData bind.
  final TransportAddress? relayPeerAddress;

  /// TURN-обёртка с XOR-PEER-ADDRESS (Data Indication).
  final Uint8List? turnWrapperPacket;

  /// Full или lite ICE implementation.
  final IceImplementation implementation;

  /// Счётчик для peer-reflexive foundation.
  final int foundationCounter;

  /// DSCP marking для response packet.
  final IceDscpMarking? responseDscp;
}

/// Результат обработки Binding request на STUN server.
///
/// RFC 8445
/// [§7.3](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3).
///
/// Spec: `docs/spec/sections/7_3_stun_server.md`.
/// Tests: `test/spec/rfc_7_3_stun_server_test.dart`.
final class StunServerBindingOutcome {
  /// Создаёт outcome обработки Binding request.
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

  /// STUN response wire-пакет.
  final Uint8List responsePacket;

  /// Обновлённое server state.
  final StunServerState state;

  /// Новая role после role conflict resolution.
  final IceRole? newLocalRole;

  /// Новый tiebreaker после role conflict.
  final int? newTiebreaker;

  /// Новые remote (peer-reflexive) кандидаты.
  final List<Candidate> newRemoteCandidates;

  /// Nomination ожидает USE-CANDIDATE response.
  final bool pendingNomination;

  /// Controlled agent отклонил nomination.
  final bool rejectNomination;

  /// In-Progress пары, отменённые при nomination.
  final List<CandidatePair> cancelledInProgressPairs;

  /// Lite ICE conclusion (§8.2), если применимо.
  final LiteConclusionOutcome? liteConclusion;
}
