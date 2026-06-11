import 'package:ice/src/agent/ice_session_state_machine.dart';
import 'package:ice/src/checklist/checklist.dart';
import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/connectivity/valid_list.dart';
import 'package:ice/src/gathering/rfc6724_address_selection.dart';
import 'package:ice/src/nomination/ice_conclusion.dart';
import 'package:ice/src/types/address_family.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/checklist_state.dart';
import 'package:ice/src/types/ice_role.dart';
import 'package:ice/src/types/ice_session_state.dart';

/// Результат lite ICE conclusion (§8.2).
final class LiteConclusionOutcome {
  const LiteConclusionOutcome({
    required this.validListSet,
    required this.checklistSet,
    required this.needsCandidateReexchange,
    required this.sessionState,
  });

  final ValidListSet validListSet;
  final ChecklistSet checklistSet;
  final bool needsCandidateReexchange;
  final IceSessionState sessionState;
}

/// Тип peer для lite-агента (§8.2).
enum LitePeerKind { full, lite }

/// Проверяет допустимость lite-to-lite pairing (§8.2).
bool canLitePairCandidates(Candidate local, Candidate remote) {
  if (local.componentId != remote.componentId) {
    return false;
  }
  if (local.address.protocol != remote.address.protocol) {
    return false;
  }
  return canPairAddresses(local.address.host, remote.address.host);
}

/// Формирует пары lite-to-lite без connectivity checks (§8.2).
List<CandidatePair> formLiteToLitePairs({
  required List<Candidate> local,
  required List<Candidate> remote,
}) {
  final pairs = <CandidatePair>[];
  for (final localCandidate in local) {
    for (final remoteCandidate in remote) {
      if (!canLitePairCandidates(localCandidate, remoteCandidate)) {
        continue;
      }
      pairs.add(CandidatePair(local: localCandidate, remote: remoteCandidate));
    }
  }
  return pairs;
}

/// Группирует пары по component ID.
Map<int, List<CandidatePair>> groupLitePairsByComponent(
  List<CandidatePair> pairs,
) {
  final groups = <int, List<CandidatePair>>{};
  for (final pair in pairs) {
    final id = pair.local.componentId;
    groups.putIfAbsent(id, () => []).add(pair);
  }
  return groups;
}

/// Выбирает пару для component (§8.2, RFC 6724 default address selection).
CandidatePair? pickLiteToLitePair(
  List<CandidatePair> pairs,
  IceRole localRole,
) {
  if (pairs.isEmpty) {
    return null;
  }
  if (pairs.length == 1) {
    return pairs.first;
  }
  return pickLitePairByRfc6724(pairs: pairs, localRole: localRole);
}

/// Завершает lite-to-lite без connectivity checks (§8.2).
LiteConclusionOutcome concludeLiteToLite({
  required String streamId,
  required List<Candidate> local,
  required List<Candidate> remote,
  required IceRole localRole,
}) {
  final pairs = formLiteToLitePairs(local: local, remote: remote);
  final byComponent = groupLitePairsByComponent(pairs);
  final built = _buildLiteValidList(byComponent, localRole);
  final allComponentsPaired = _allComponentsPaired(byComponent, local);
  final completed = built.allSingle && allComponentsPaired;
  final checklistState = completed
      ? ChecklistState.completed
      : ChecklistState.running;

  final checklistSet = ChecklistSet(
    checklists: [
      Checklist(streamId: streamId, pairs: const [], state: checklistState),
    ],
  );
  final validListSet = ValidListSet(lists: {streamId: built.validList});

  return LiteConclusionOutcome(
    validListSet: validListSet,
    checklistSet: checklistSet,
    needsCandidateReexchange: !built.allSingle && allComponentsPaired,
    sessionState: completed
        ? IceSessionState.completed
        : computeIceSessionState(checklistSet),
  );
}

/// Lite + full: nomination принята → nominated → Completed (§8.2).
LiteConclusionOutcome onLiteFullNominationAccepted({
  required String streamId,
  required ValidListSet validListSet,
  required ChecklistSet checklistSet,
  required CandidatePair nominatedPair,
}) {
  final list = validListSet
      .validListFor(streamId)
      .markPairNominated(nominatedPair);
  final updatedValid = validListSet.withValidList(streamId, list);
  final updatedChecklists = concludeChecklistSet(
    checklistSet: checklistSet,
    validListSet: updatedValid,
  );

  return LiteConclusionOutcome(
    validListSet: updatedValid,
    checklistSet: updatedChecklists,
    needsCandidateReexchange: false,
    sessionState: computeIceSessionState(updatedChecklists),
  );
}

/// Проверяет готовность lite+full к Completed (§8.2).
bool isLiteFullSessionComplete({
  required ValidList validList,
  required Set<int> componentIds,
}) {
  for (final componentId in componentIds) {
    if (!validList.hasNominatedForComponent(componentId)) {
      return false;
    }
  }
  return componentIds.isNotEmpty;
}

({ValidList validList, bool allSingle}) _buildLiteValidList(
  Map<int, List<CandidatePair>> byComponent,
  IceRole localRole,
) {
  var validList = const ValidList();
  var allSingle = true;
  for (final entry in byComponent.entries) {
    if (entry.value.length > 1) {
      allSingle = false;
    }
    final pick = pickLiteToLitePair(entry.value, localRole);
    if (pick != null) {
      validList = validList.addPair(pick);
    }
  }
  return (validList: validList, allSingle: allSingle);
}

bool _allComponentsPaired(
  Map<int, List<CandidatePair>> byComponent,
  List<Candidate> local,
) {
  final componentIds = <int>{};
  for (final candidate in local) {
    componentIds.add(candidate.componentId);
  }
  for (final componentId in componentIds) {
    final pairs = byComponent[componentId];
    if (pairs == null || pairs.isEmpty) {
      return false;
    }
  }
  return componentIds.isNotEmpty;
}
