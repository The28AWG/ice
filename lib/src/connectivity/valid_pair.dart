import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/checklist/pair_priority.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/ice_role.dart';
import 'package:ice/src/types/transport_address.dart';

/// Строит valid pair из resolved local и remote candidates.
///
/// RFC 8445
/// [§7.2.5.3.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.3.2).
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
CandidatePair constructValidPair({
  required Candidate localCandidate,
  required Candidate remoteCandidate,
}) => CandidatePair(local: localCandidate, remote: remoteCandidate);

/// Ищет пару в checklist set по local и remote кандидатам.
///
/// RFC 8445
/// [§7.2.5.3.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.3.2)
/// case 2.
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
({String streamId, CandidatePair pair})? findPairInChecklistSet({
  required ChecklistSet set,
  required Candidate local,
  required Candidate remote,
}) {
  for (final checklist in set.checklists) {
    for (final pair in checklist.pairs) {
      if (pair.local == local && pair.remote == remote) {
        return (streamId: checklist.streamId, pair: pair);
      }
    }
  }
  return null;
}

/// Запрос target checklist/valid list для добавления valid pair.
///
/// RFC 8445
/// [§7.2.5.3.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.3.2).
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
final class ValidListTargetQuery {
  const ValidListTargetQuery({
    required this.set,
    required this.checkStreamId,
    required this.checkPair,
    required this.validPair,
    required this.localRole,
  });

  final ChecklistSet set;
  final String checkStreamId;
  final CandidatePair checkPair;
  final CandidatePair validPair;
  final IceRole localRole;
}

/// Определяет checklist и pair для добавления в valid list (cases 1–3).
///
/// RFC 8445
/// [§7.2.5.3.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.3.2).
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
({String streamId, CandidatePair pairToAdd}) resolveValidListTarget(
  ValidListTargetQuery query,
) {
  if (query.validPair.local == query.checkPair.local &&
      query.validPair.remote == query.checkPair.remote) {
    return (streamId: query.checkStreamId, pairToAdd: query.validPair);
  }

  final existing = findPairInChecklistSet(
    set: query.set,
    local: query.validPair.local,
    remote: query.validPair.remote,
  );
  if (existing != null) {
    return (streamId: existing.streamId, pairToAdd: existing.pair);
  }

  final priority = computePairPriorityForRole(
    local: query.validPair.local,
    remote: query.validPair.remote,
    localRole: query.localRole,
  );
  final withPriority = query.validPair.copyWith(
    local: query.validPair.local.copyWith(priority: priority),
  );
  return (streamId: query.checkStreamId, pairToAdd: withPriority);
}

/// Remote candidate по destination address исходного check request.
///
/// RFC 8445
/// [§7.2.5.3.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.3.2).
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
Candidate remoteCandidateForDestination({
  required Candidate template,
  required TransportAddress destination,
}) {
  if (template.address == destination) {
    return template;
  }
  return template.copyWith(address: destination);
}
