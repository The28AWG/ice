import 'dart:typed_data';

import 'package:ice/src/gathering/gather_keepalive.dart';
import 'package:ice/src/keepalive/gather_binding_refresh.dart';
import 'package:ice/src/keepalive/turn_refresh.dart';
import 'package:ice/src/types/candidate_type.dart';
import 'package:ice/src/types/transport_address.dart';

/// Long-term credentials для TURN server refresh.
///
/// RFC 5766 (TURN); RFC 8445
/// [§11](https://datatracker.ietf.org/doc/html/rfc8445#section-11).
final class TurnServerCredentials {
  /// Создаёт TURN long-term credentials.
  const TurnServerCredentials({required this.username, required this.password});

  /// TURN username.
  final String username;

  /// TURN password.
  final String password;
}

/// Путь отправки candidate binding refresh (srflx STUN или TURN Refresh).
///
/// RFC 8445
/// [§5.1.1.4](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.4),
/// [§11](https://datatracker.ietf.org/doc/html/rfc8445#section-11)
/// (R10).
final class CandidateBindingRefreshPath {
  /// Создаёт wire send path для binding refresh.
  const CandidateBindingRefreshPath({
    required this.target,
    required this.source,
    required this.destination,
    required this.packet,
  });

  /// Keepalive target (srflx/relayed candidate).
  final GatherKeepaliveTarget target;

  /// Source transport address.
  final TransportAddress source;

  /// Destination STUN/TURN server.
  final TransportAddress destination;

  /// STUN Binding или TURN Refresh wire packet.
  final Uint8List packet;
}

/// Строит wire-пакет refresh для srflx/relayed keepalive target.
///
/// RFC 8445
/// [§5.1.1.4](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.4);
/// RFC 5766 (TURN Refresh).
///
/// Spec: `docs/spec/sections/11_keepalives.md`.
/// Tests: `test/spec/rfc_11_keepalives_test.dart`.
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
