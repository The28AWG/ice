import 'package:ice/src/gathering/foundation_assigner.dart';
import 'package:ice/src/keepalive/candidate_keepalive.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/ice_session_state.dart';
import 'package:ice/src/types/transport_address.dart';

/// Цель keepalive для srflx/relayed кандидата во время gathering.
///
/// RFC 8445
/// [§5.1.1.4](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.4).
///
/// Spec: `docs/spec/sections/5_1_1_gathering.md`.
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
final class GatherKeepaliveTarget {
  /// Создаёт keepalive target для srflx/relayed binding refresh.
  const GatherKeepaliveTarget({
    required this.candidate,
    required this.refreshServer,
    required this.localBase,
  });

  /// Кандидат, требующий refresh binding.
  final Candidate candidate;

  /// STUN/TURN server для refresh транзакции.
  final TransportAddress refreshServer;

  /// Local base address для отправки refresh.
  final TransportAddress localBase;
}

/// Строит keepalive targets для srflx/relayed кандидатов.
///
/// RFC 8445
/// [§5.1.1.4](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.4).
///
/// Spec: `docs/spec/sections/5_1_1_gathering.md`.
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
List<GatherKeepaliveTarget> buildGatherKeepaliveTargets(
  List<Candidate> candidates,
  Map<Candidate, ServerCandidateMeta> meta,
) {
  final targets = <GatherKeepaliveTarget>[];
  for (final candidate in candidates) {
    if (!shouldMaintainCandidateBinding(
      type: candidate.type,
      sessionState: IceSessionState.running,
    )) {
      continue;
    }
    final server = meta[candidate]?.server;
    if (server == null) {
      continue;
    }
    targets.add(
      GatherKeepaliveTarget(
        candidate: candidate,
        refreshServer: server,
        localBase: candidate.base,
      ),
    );
  }
  return targets;
}
