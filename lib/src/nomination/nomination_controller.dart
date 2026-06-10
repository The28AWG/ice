import 'package:ice/src/checklist/pair_priority.dart';
import 'package:ice/src/connectivity/triggered_check_queue.dart';
import 'package:ice/src/connectivity/valid_list.dart';
import 'package:ice/src/nomination/ice_options.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/ice_role.dart';
import 'package:ice/src/types/pair_state.dart';

/// План nomination check с USE-CANDIDATE (§8.1.1).
final class NominationPlan {
  const NominationPlan({
    required this.streamId,
    required this.pair,
  });

  final String streamId;
  final CandidatePair pair;
}

/// Выбирает valid pair для nomination (§8.1.1).
CandidatePair? selectPairForNomination({
  required ValidList validList,
  required int componentId,
  required IceRole localRole,
}) {
  if (localRole != IceRole.controlling) {
    return null;
  }
  if (validList.hasNominatedForComponent(componentId)) {
    return null;
  }

  CandidatePair? best;
  var bestPriority = -1;
  for (final pair in validList.pairs) {
    if (pair.local.componentId != componentId || pair.nominated) {
      continue;
    }
    final priority = computePairPriorityForRole(
      local: pair.local,
      remote: pair.remote,
      localRole: localRole,
    );
    if (priority > bestPriority) {
      bestPriority = priority;
      best = pair;
    }
  }
  return best;
}

/// Следующий component без nomination в valid list.
int? nextComponentForNomination(ValidList validList) {
  for (final componentId in validList.componentIds()) {
    if (!validList.hasNominatedForComponent(componentId)) {
      return componentId;
    }
  }
  return null;
}

/// Готовит nomination: enqueue triggered + USE-CANDIDATE (§8.1.1).
NominationPlan? prepareNomination({
  required String streamId,
  required ValidList validList,
  required IceRole localRole,
  required TriggeredCheckQueue triggeredQueue,
}) {
  final componentId = nextComponentForNomination(validList);
  if (componentId == null) {
    return null;
  }

  final pair = selectPairForNomination(
    validList: validList,
    componentId: componentId,
    localRole: localRole,
  );
  if (pair == null) {
    return null;
  }

  final waiting = pair.copyWith(state: PairState.waiting);
  triggeredQueue.enqueue(waiting, nominate: true);
  return NominationPlan(streamId: streamId, pair: waiting);
}

/// Selected pair при aggressive nomination (§8.1.1, RFC 5245).
CandidatePair? resolveSelectedPair({
  required ValidList validList,
  required int componentId,
  required IceRole localRole,
  required Set<String> iceOptions,
}) {
  final nominated = validList.nominatedPairsForComponent(componentId);
  if (nominated.isEmpty) {
    return null;
  }
  if (nominated.length == 1 || IceOptions.supportsIce2(iceOptions)) {
    return nominated.first;
  }

  CandidatePair? best;
  var bestPriority = -1;
  for (final pair in nominated) {
    final priority = computePairPriorityForRole(
      local: pair.local,
      remote: pair.remote,
      localRole: localRole,
    );
    if (priority > bestPriority) {
      bestPriority = priority;
      best = pair;
    }
  }
  return best;
}
