import 'package:ice/src/connectivity/ta_rto.dart';
import 'package:ice/src/gathering/foundation_assigner.dart';
import 'package:ice/src/gathering/gather_keepalive.dart';
import 'package:ice/src/gathering/gather_scheduler.dart';
import 'package:ice/src/gathering/gather_transport.dart';
import 'package:ice/src/gathering/host_gatherer.dart';
import 'package:ice/src/gathering/redundant_candidates.dart';
import 'package:ice/src/gathering/stun_turn_gatherer.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/candidate_type.dart';
import 'package:ice/src/types/transport_address.dart';

/// Вход full gathering (§5.1.1).
///
/// RFC 8445
/// [§5.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1).
///
/// Spec: `docs/spec/sections/5_1_1_gathering.md`.
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
final class FullGatherInput {
  const FullGatherInput({
    required this.hostInput,
    this.stunServers = const [],
    this.turnServers = const [],
    this.transport,
    this.gatherStun = true,
    this.gatherTurn = true,
    this.ta = defaultTa,
  });

  final HostGatherInput hostInput;
  final List<TransportAddress> stunServers;
  final List<TransportAddress> turnServers;
  final GatherTransport? transport;
  final bool gatherStun;
  final bool gatherTurn;
  final Duration ta;
}

/// Результат full gathering (§5.1.1).
///
/// RFC 8445
/// [§5.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1).
///
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
final class FullGatherResult {
  const FullGatherResult({
    required this.candidates,
    required this.keepaliveTargets,
  });

  final List<Candidate> candidates;
  final List<GatherKeepaliveTarget> keepaliveTargets;
}

/// Оркестрация gathering: host → STUN/TURN → foundation → prune (§5.1.1).
///
/// RFC 8445
/// [§5.1.1](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1).
///
/// Spec: `docs/spec/sections/5_1_1_gathering.md`.
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
Future<FullGatherResult> gatherCandidates(FullGatherInput input) async {
  final hosts = gatherHostCandidates(input.hostInput);
  final serverPart = await _gatherServerCandidates(input, hosts);
  var all = <Candidate>[...hosts, ...serverPart.candidates];
  final hostMeta = <Candidate, ServerCandidateMeta>{};
  for (final host in hosts) {
    hostMeta[host] = const ServerCandidateMeta();
  }
  final combinedMeta = <Candidate, ServerCandidateMeta>{
    ...hostMeta,
    ...serverPart.meta,
  };

  final keyedMeta = _keyServerMeta(combinedMeta);
  all = assignGatheringFoundations(all, combinedMeta);
  all = eliminateRedundantCandidates(all);

  final keepalives = buildGatherKeepaliveTargets(
    all,
    _rebuildServerMeta(all, keyedMeta),
  );

  return FullGatherResult(candidates: all, keepaliveTargets: keepalives);
}

Future<({List<Candidate> candidates, Map<Candidate, ServerCandidateMeta> meta})>
_gatherServerCandidates(FullGatherInput input, List<Candidate> hosts) async {
  if (input.transport == null) {
    return (
      candidates: <Candidate>[],
      meta: <Candidate, ServerCandidateMeta>{},
    );
  }
  final work = planGatherWork(
    GatherWorkPlan(
      hostCandidates: _hostCandidates(hosts),
      stunServers: input.stunServers,
      turnServers: input.turnServers,
      gatherStun: input.gatherStun,
      gatherTurn: input.gatherTurn,
    ),
  );
  final serverResult = await gatherServerCandidates(
    ServerGatherInput(work: work, transport: input.transport!, ta: input.ta),
  );
  return (candidates: serverResult.candidates, meta: serverResult.meta);
}

List<Candidate> _hostCandidates(List<Candidate> candidates) {
  final hosts = <Candidate>[];
  for (final candidate in candidates) {
    if (candidate.type == CandidateType.host) {
      hosts.add(candidate);
    }
  }
  return hosts;
}

String _candidateMetaKey(Candidate candidate) =>
    '${candidate.type.name}:${candidate.address}:'
    '${candidate.base.host}:${candidate.componentId}';

Map<String, ServerCandidateMeta> _keyServerMeta(
  Map<Candidate, ServerCandidateMeta> meta,
) {
  final keyed = <String, ServerCandidateMeta>{};
  for (final entry in meta.entries) {
    keyed[_candidateMetaKey(entry.key)] = entry.value;
  }
  return keyed;
}

Map<Candidate, ServerCandidateMeta> _rebuildServerMeta(
  List<Candidate> candidates,
  Map<String, ServerCandidateMeta> keyed,
) {
  final meta = <Candidate, ServerCandidateMeta>{};
  for (final candidate in candidates) {
    final serverMeta = keyed[_candidateMetaKey(candidate)];
    if (serverMeta != null) {
      meta[candidate] = serverMeta;
    }
  }
  return meta;
}
