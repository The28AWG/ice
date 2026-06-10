import 'package:ice/src/gathering/foundation_assigner.dart';
import 'package:ice/src/keepalive/candidate_keepalive.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/ice_session_state.dart';
import 'package:ice/src/types/transport_address.dart';

/// Цель keepalive для srflx/relayed (§5.1.1.4).
final class GatherKeepaliveTarget {
  const GatherKeepaliveTarget({
    required this.candidate,
    required this.refreshServer,
    required this.localBase,
  });

  final Candidate candidate;
  final TransportAddress refreshServer;
  final TransportAddress localBase;
}

/// Строит keepalive targets для srflx/relayed (§5.1.1.4).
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
