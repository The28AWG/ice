import 'package:ice/src/checklist/checklist.dart';
import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/checklist/pair_foundation.dart';
import 'package:ice/src/checklist/pair_priority.dart';
import 'package:ice/src/checklist/pair_state_init.dart';
import 'package:ice/src/checklist/pair_state_transition.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/ice_role.dart';
import 'package:ice/src/types/pair_state.dart';

/// Инициализирует состояния пар в checklist set (§6.1.2.6).
ChecklistSet initializePairStates({
  required ChecklistSet set,
  required IceRole localRole,
}) {
  final waitingFoundations = <String>{};
  final checklists = <Checklist>[];
  for (final checklist in set.checklists) {
    checklists.add(
      initChecklistPairStates(
        checklist: checklist,
        localRole: localRole,
        waitingFoundations: waitingFoundations,
      ),
    );
  }
  return ChecklistSet(checklists: checklists);
}

/// Highest priority, then lowest component ID (§6.1.4.2 шаг 3).
CandidatePair? _pickByPriorityThenLowestComponent(
  List<CandidatePair> pairs,
  IceRole localRole,
) {
  if (pairs.isEmpty) {
    return null;
  }
  CandidatePair? best;
  for (final pair in pairs) {
    if (best == null) {
      best = pair;
      continue;
    }
    final pairPriority = computePairPriorityForRole(
      local: pair.local,
      remote: pair.remote,
      localRole: localRole,
    );
    final bestPriority = computePairPriorityForRole(
      local: best.local,
      remote: best.remote,
      localRole: localRole,
    );
    if (pairPriority > bestPriority) {
      best = pair;
      continue;
    }
    if (pairPriority < bestPriority) {
      continue;
    }
    if (pair.local.componentId < best.local.componentId) {
      best = pair;
    }
  }
  return best;
}

/// Выбирает Waiting-пару с наивысшим priority (§6.1.4.2 шаг 3).
CandidatePair? pickHighestWaitingPair(
  Checklist checklist,
  IceRole localRole,
) {
  final waiting = <CandidatePair>[];
  for (final pair in checklist.pairs) {
    if (pair.state == PairState.waiting) {
      waiting.add(pair);
    }
  }
  return _pickByPriorityThenLowestComponent(waiting, localRole);
}

/// Unfreeze eligible Frozen пар во всём checklist set (§6.1.4.2 шаг 2).
ChecklistSet unfreezeEligibleFrozenInChecklist({
  required ChecklistSet set,
  required String streamId,
  required IceRole localRole,
}) {
  assert(streamId.isNotEmpty);
  return unfreezeEligibleFrozenInSet(set: set, localRole: localRole);
}

/// Unfreeze Frozen foundation без Waiting/In-Progress в set (§6.1.4.2).
ChecklistSet unfreezeEligibleFrozenInSet({
  required ChecklistSet set,
  required IceRole localRole,
}) {
  final foundations = <String>{};
  for (final checklist in set.checklists) {
    for (final pair in checklist.pairs) {
      if (pair.state == PairState.frozen) {
        foundations.add(computePairFoundation(pair));
      }
    }
  }

  var current = set;
  for (final foundation in foundations) {
    if (_hasWaitingOrInProgressForFoundationInSet(current, foundation)) {
      continue;
    }
    current = unfreezeNextPairForFoundation(
      set: current,
      foundation: foundation,
      localRole: localRole,
    );
  }
  return current;
}

bool _hasWaitingOrInProgressForFoundationInSet(
  ChecklistSet set,
  String foundation,
) {
  for (final checklist in set.checklists) {
    if (_hasWaitingOrInProgressForFoundation(checklist, foundation)) {
      return true;
    }
  }
  return false;
}

/// Переводит пару в In-Progress (triggered или ordinary check).
ChecklistSet markPairInProgress({
  required ChecklistSet set,
  required String streamId,
  required CandidatePair target,
}) =>
    applyPairStateTransition(
      PairStateTransition(
        set: set,
        streamId: streamId,
        target: target,
        newState: PairState.inProgress,
        expectedState: PairState.waiting,
      ),
    );

/// Waiting → In-Progress при отправке check (§6.1.2.6).
ChecklistSet onCheckSent({
  required ChecklistSet set,
  required String streamId,
  required CandidatePair target,
}) =>
    applyPairStateTransition(
      PairStateTransition(
        set: set,
        streamId: streamId,
        target: target,
        newState: PairState.inProgress,
        expectedState: PairState.waiting,
      ),
    );

/// Переводит пару в Succeeded без проверки предыдущего state (§7.2.5.3.3).
ChecklistSet markPairSucceeded({
  required ChecklistSet set,
  required String streamId,
  required CandidatePair target,
}) {
  final foundation = computePairFoundation(target);
  var updated = applyPairStateTransition(
    PairStateTransition(
      set: set,
      streamId: streamId,
      target: target,
      newState: PairState.succeeded,
    ),
  );
  return _unfreezeAllFrozenWithFoundation(updated, foundation);
}

/// In-Progress → Succeeded и unfreeze foundation (§7.2.5.3.3).
ChecklistSet onCheckSucceeded({
  required ChecklistSet set,
  required String streamId,
  required CandidatePair target,
}) {
  final foundation = computePairFoundation(target);
  var updated = applyPairStateTransition(
    PairStateTransition(
      set: set,
      streamId: streamId,
      target: target,
      newState: PairState.succeeded,
      expectedState: PairState.inProgress,
    ),
  );
  return _unfreezeAllFrozenWithFoundation(updated, foundation);
}

/// In-Progress → Failed (§6.1.2.6).
ChecklistSet onCheckFailed({
  required ChecklistSet set,
  required String streamId,
  required CandidatePair target,
}) =>
    applyPairStateTransition(
      PairStateTransition(
        set: set,
        streamId: streamId,
        target: target,
        newState: PairState.failed,
        expectedState: PairState.inProgress,
      ),
    );

/// Unfreeze одну Frozen пару per foundation (§6.1.4.2 шаг 2).
ChecklistSet unfreezeNextPairForFoundation({
  required ChecklistSet set,
  required String foundation,
  required IceRole localRole,
}) {
  for (final checklist in set.checklists) {
    if (_hasWaitingOrInProgressForFoundation(checklist, foundation)) {
      continue;
    }
    final candidate = _pickFrozenPairForFoundation(
      checklist,
      foundation,
      localRole,
    );
    if (candidate == null) {
      continue;
    }
    return applyPairStateTransition(
      PairStateTransition(
        set: set,
        streamId: checklist.streamId,
        target: candidate,
        newState: PairState.waiting,
        expectedState: PairState.frozen,
      ),
    );
  }
  return set;
}

bool _hasWaitingOrInProgressForFoundation(
  Checklist checklist,
  String foundation,
) {
  for (final pair in checklist.pairs) {
    if (computePairFoundation(pair) != foundation) {
      continue;
    }
    if (pair.state == PairState.waiting ||
        pair.state == PairState.inProgress) {
      return true;
    }
  }
  return false;
}

CandidatePair? _pickFrozenPairForFoundation(
  Checklist checklist,
  String foundation,
  IceRole localRole,
) {
  final frozen = <CandidatePair>[];
  for (final pair in checklist.pairs) {
    if (pair.state != PairState.frozen) {
      continue;
    }
    if (computePairFoundation(pair) != foundation) {
      continue;
    }
    frozen.add(pair);
  }
  return pickPairForUnfreeze(frozen, localRole);
}

/// §7.2.5.3.3 — все Frozen с тем же pair foundation → Waiting.
ChecklistSet _unfreezeAllFrozenWithFoundation(
  ChecklistSet set,
  String foundation,
) {
  final checklists = <Checklist>[];
  for (final checklist in set.checklists) {
    final pairs = <CandidatePair>[];
    for (final pair in checklist.pairs) {
      if (pair.state == PairState.frozen &&
          computePairFoundation(pair) == foundation) {
        pairs.add(pair.copyWith(state: PairState.waiting));
      } else {
        pairs.add(pair);
      }
    }
    checklists.add(checklist.copyWith(pairs: pairs));
  }
  return ChecklistSet(checklists: checklists);
}
