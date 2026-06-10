import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/checklist/pair_priority.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/ice_role.dart';
import 'package:ice/src/types/transport_address.dart';

/// Строит valid pair из mapped address и destination (§7.2.5.3.2).
CandidatePair constructValidPair({
  required Candidate localCandidate,
  required Candidate remoteCandidate,
}) =>
    CandidatePair(
      local: localCandidate,
      remote: remoteCandidate,
    );

/// Ищет пару в checklist set по local/remote кандидатам.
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

/// Запрос target valid list (§7.2.5.3.2).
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

/// Добавляет valid pair в valid list (§7.2.5.3.2 cases 1–3).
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

/// Remote candidate по destination address check request.
Candidate remoteCandidateForDestination({
  required Candidate template,
  required TransportAddress destination,
}) {
  if (template.address == destination) {
    return template;
  }
  return template.copyWith(address: destination);
}
