import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/transport_address.dart';

/// Уникальные endpoints для приёма STUN/data после exchange (§5.3 R5).
///
/// RFC 8445
/// [§5.3](https://datatracker.ietf.org/doc/html/rfc8445#section-5.3).
///
/// Spec: `docs/spec/sections/5_3_candidate_exchange.md`.
/// Tests: `test/spec/rfc_5_3_candidate_exchange_test.dart`.
Set<TransportAddress> requiredReceiveEndpoints(
  List<Candidate> localCandidates,
) {
  final endpoints = <TransportAddress>{};
  for (final candidate in localCandidates) {
    endpoints.add(candidate.address);
    if (candidate.base != candidate.address) {
      endpoints.add(candidate.base);
    }
  }
  return endpoints;
}

/// Проверяет готовность transport layer слушать все endpoints (§5.3 R5).
///
/// RFC 8445
/// [§5.3](https://datatracker.ietf.org/doc/html/rfc8445#section-5.3).
///
/// Tests: `test/spec/rfc_5_3_candidate_exchange_test.dart`.
bool isReceiveReadyAfterExchange({
  required List<Candidate> localCandidates,
  required Set<TransportAddress> listeningOn,
}) {
  if (localCandidates.isEmpty) {
    return false;
  }
  final required = requiredReceiveEndpoints(localCandidates);
  for (final endpoint in required) {
    if (!listeningOn.contains(endpoint)) {
      return false;
    }
  }
  return true;
}

/// Endpoints без активного listener (§5.3 R5).
///
/// RFC 8445
/// [§5.3](https://datatracker.ietf.org/doc/html/rfc8445#section-5.3).
///
/// Tests: `test/spec/rfc_5_3_candidate_exchange_test.dart`.
List<TransportAddress> missingReceiveEndpoints({
  required List<Candidate> localCandidates,
  required Set<TransportAddress> listeningOn,
}) {
  final missing = <TransportAddress>[];
  final required = requiredReceiveEndpoints(localCandidates);
  for (final endpoint in required) {
    if (!listeningOn.contains(endpoint)) {
      missing.add(endpoint);
    }
  }
  return missing;
}
