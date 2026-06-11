import 'package:ice/src/gathering/candidate_priority.dart';
import 'package:ice/src/gathering/foundation_assigner.dart';
import 'package:ice/src/gathering/gather_scheduler.dart';
import 'package:ice/src/gathering/gather_transport.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/candidate_type.dart';
import 'package:ice/src/types/foundation.dart';
import 'package:ice/src/types/transport_address.dart';

/// Результат server gathering (§5.1.1.2).
///
/// RFC 8445
/// [§5.1.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.2).
///
/// Spec: `docs/spec/sections/5_1_1_gathering.md`.
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
final class ServerGatherResult {
  const ServerGatherResult({required this.candidates, required this.meta});

  final List<Candidate> candidates;
  final Map<Candidate, ServerCandidateMeta> meta;
}

/// Вход server gathering (§5.1.1.2).
///
/// RFC 8445
/// [§5.1.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.2).
///
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
final class ServerGatherInput {
  const ServerGatherInput({
    required this.work,
    required this.transport,
    required this.ta,
    this.relayLocalPreference = 65534,
    this.delay,
  });

  final List<GatherWorkItem> work;
  final GatherTransport transport;
  final Duration ta;
  final int relayLocalPreference;
  final TaDelay? delay;
}

/// Собирает srflx/relayed через [GatherTransport] (§5.1.1.2).
///
/// RFC 8445
/// [§5.1.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-5.1.1.2).
///
/// Spec: `docs/spec/sections/5_1_1_gathering.md`.
/// Tests: `test/spec/rfc_5_1_1_gathering_test.dart`.
Future<ServerGatherResult> gatherServerCandidates(
  ServerGatherInput input,
) async {
  final candidates = <Candidate>[];
  final meta = <Candidate, ServerCandidateMeta>{};

  await runGatherWorkPaced(
    work: input.work,
    ta: input.ta,
    delay: input.delay ?? _defaultTaDelay,
    onItem: (item) async {
      final gathered = await _processWorkItem(
        item: item,
        transport: input.transport,
        relayLocalPreference: input.relayLocalPreference,
      );
      for (final entry in gathered.entries) {
        candidates.add(entry.key);
        meta[entry.key] = entry.value;
      }
    },
  );

  return ServerGatherResult(candidates: candidates, meta: meta);
}

Future<Map<Candidate, ServerCandidateMeta>> _processWorkItem({
  required GatherWorkItem item,
  required GatherTransport transport,
  required int relayLocalPreference,
}) {
  final host = item.hostCandidate;
  final server = item.server;

  if (server is StunServerTarget) {
    return _stunBinding(host, server.address, transport);
  }
  return _turnAllocate(host, server.address, transport, relayLocalPreference);
}

Future<Map<Candidate, ServerCandidateMeta>> _stunBinding(
  Candidate host,
  TransportAddress stunServer,
  GatherTransport transport,
) async {
  final response = await transport.stunBinding(
    StunBindingGatherRequest(localBase: host.base, stunServer: stunServer),
  );
  if (response == null) {
    return {};
  }
  final srflx = _buildServerReflexive(host, response.mappedAddress);
  return {srflx: ServerCandidateMeta(server: stunServer)};
}

Future<Map<Candidate, ServerCandidateMeta>> _turnAllocate(
  Candidate host,
  TransportAddress turnServer,
  GatherTransport transport,
  int relayLocalPreference,
) async {
  final allocate = await transport.turnAllocate(
    TurnAllocateGatherRequest(localBase: host.base, turnServer: turnServer),
  );

  if (allocate.outcome == TurnAllocateOutcome.resourceExhausted) {
    return _stunBinding(host, turnServer, transport);
  }
  if (allocate.outcome != TurnAllocateOutcome.success ||
      allocate.result == null) {
    return {};
  }

  final result = allocate.result!;
  final gathered = <Candidate, ServerCandidateMeta>{};
  final srflx = _buildServerReflexive(host, result.mappedAddress);
  gathered[srflx] = ServerCandidateMeta(server: turnServer);

  if (!isRelayedIdenticalToHost(result.relayedAddress, host)) {
    final relayed = _buildRelayed(
      host,
      result.relayedAddress,
      relayLocalPreference,
    );
    gathered[relayed] = ServerCandidateMeta(server: turnServer);
  }
  return gathered;
}

/// Relayed ≡ host → discard (§5.1.1.2 R8).
bool isRelayedIdenticalToHost(TransportAddress relayed, Candidate host) =>
    relayed == host.address;

Candidate _buildServerReflexive(Candidate host, TransportAddress mapped) {
  final priority = computeCandidatePriorityForType(
    type: CandidateType.serverReflexive,
    localPreference: (host.priority >> 8) & 0xFFFF,
    componentId: host.componentId,
  );
  return Candidate(
    address: mapped,
    type: CandidateType.serverReflexive,
    priority: priority,
    foundation: Foundation.create('pending'),
    base: host.base,
    componentId: host.componentId,
    relatedAddress: host.address,
  );
}

Candidate _buildRelayed(
  Candidate host,
  TransportAddress relayed,
  int relayLocalPreference,
) {
  final priority = computeCandidatePriorityForType(
    type: CandidateType.relayed,
    localPreference: relayLocalPreference,
    componentId: host.componentId,
  );
  return Candidate(
    address: relayed,
    type: CandidateType.relayed,
    priority: priority,
    foundation: Foundation.create('pending'),
    base: relayed,
    componentId: host.componentId,
    relatedAddress: host.address,
  );
}

Future<void> _defaultTaDelay(Duration ta) => Future<void>.delayed(ta);
