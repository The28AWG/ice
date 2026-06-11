import 'package:ice/src/gathering/candidate_foundation.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/candidate_type.dart';
import 'package:ice/src/types/foundation.dart';
import 'package:ice/src/types/transport_address.dart';

/// Обнаруживает новый local peer-reflexive candidate по mapped address.
///
/// RFC 8445
/// [§7.2.5.3.1](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.3.1).
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
Candidate? discoverPeerReflexiveCandidate({
  required TransportAddress mappedAddress,
  required List<Candidate> localCandidates,
  required Candidate checkLocalCandidate,
  required int requestPriority,
}) {
  for (final candidate in localCandidates) {
    if (candidate.address == mappedAddress) {
      return null;
    }
  }

  return Candidate(
    address: mappedAddress,
    type: CandidateType.peerReflexive,
    priority: requestPriority,
    foundation: computePeerReflexiveFoundation(checkLocalCandidate),
    base: checkLocalCandidate.base,
    componentId: checkLocalCandidate.componentId,
  );
}

/// Возвращает local candidate для mapped address (известный или prflx).
///
/// RFC 8445
/// [§7.2.5.3.1](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.3.1).
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
Candidate resolveLocalCandidateForMapped({
  required TransportAddress mappedAddress,
  required List<Candidate> localCandidates,
  required Candidate checkLocalCandidate,
  required int requestPriority,
}) {
  for (final candidate in localCandidates) {
    if (candidate.address == mappedAddress) {
      return candidate;
    }
  }

  final prflx = discoverPeerReflexiveCandidate(
    mappedAddress: mappedAddress,
    localCandidates: localCandidates,
    checkLocalCandidate: checkLocalCandidate,
    requestPriority: requestPriority,
  );
  return prflx!;
}

/// Вход remote peer-reflexive discovery при приёме STUN request.
///
/// RFC 8445
/// [§7.3.1.3](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3.1.3).
///
/// Spec: `docs/spec/sections/7_3_stun_server.md`.
final class RemotePrflxDiscovery {
  const RemotePrflxDiscovery({
    required this.sourceAddress,
    required this.remoteCandidates,
    required this.requestPriority,
    required this.componentId,
    this.foundationCounter = 0,
  });

  final TransportAddress sourceAddress;
  final List<Candidate> remoteCandidates;
  final int requestPriority;
  final int componentId;
  final int foundationCounter;
}

/// Обучает remote peer-reflexive candidate по source address запроса.
///
/// RFC 8445
/// [§7.3.1.3](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3.1.3).
///
/// Spec: `docs/spec/sections/7_3_stun_server.md`.
/// Tests: `test/spec/rfc_7_3_stun_server_test.dart`.
Candidate? learnRemotePeerReflexiveCandidate(RemotePrflxDiscovery input) {
  for (final candidate in input.remoteCandidates) {
    if (candidate.address == input.sourceAddress) {
      return null;
    }
  }

  return Candidate(
    address: input.sourceAddress,
    type: CandidateType.peerReflexive,
    priority: input.requestPriority,
    foundation: Foundation.create('rprflx:${input.foundationCounter}'),
    base: input.sourceAddress,
    componentId: input.componentId,
  );
}
