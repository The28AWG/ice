import 'dart:typed_data';

import 'package:ice/src/gathering/gather_keepalive.dart';
import 'package:ice/src/keepalive/gather_binding_refresh.dart';
import 'package:ice/src/keepalive/turn_refresh.dart';
import 'package:ice/src/types/candidate_type.dart';
import 'package:ice/src/types/transport_address.dart';

/// Long-term credentials TURN server (RFC 5766).
final class TurnServerCredentials {
  const TurnServerCredentials({
    required this.username,
    required this.password,
  });

  final String username;
  final String password;
}

/// Путь отправки candidate binding refresh (§5.1.1.4, §11 R10).
final class CandidateBindingRefreshPath {
  const CandidateBindingRefreshPath({
    required this.target,
    required this.source,
    required this.destination,
    required this.packet,
  });

  final GatherKeepaliveTarget target;
  final TransportAddress source;
  final TransportAddress destination;
  final Uint8List packet;
}

/// Строит wire-пакет refresh для srflx/relayed target (§5.1.1.4).
CandidateBindingRefreshPath? buildCandidateBindingRefreshPath({
  required GatherKeepaliveTarget target,
  TurnServerCredentials? turnCredentials,
  int? turnLifetimeSeconds,
}) {
  if (target.candidate.type == CandidateType.relayed) {
    if (turnCredentials == null) {
      return null;
    }
    return CandidateBindingRefreshPath(
      target: target,
      source: target.localBase,
      destination: target.refreshServer,
      packet: buildTurnRefreshRequest(
        TurnRefreshRequest(
          username: turnCredentials.username,
          password: turnCredentials.password,
          lifetimeSeconds: turnLifetimeSeconds,
        ),
      ),
    );
  }

  if (target.candidate.type == CandidateType.serverReflexive) {
    return CandidateBindingRefreshPath(
      target: target,
      source: target.localBase,
      destination: target.refreshServer,
      packet: buildGatherBindingRefreshRequest(),
    );
  }

  return null;
}
