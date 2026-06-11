import 'package:ice/src/checklist/checklist.dart';
import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/checklist/pair_foundation.dart';
import 'package:ice/src/checklist/pair_priority.dart';
import 'package:ice/src/checklist/pair_state_init.dart';
import 'package:ice/src/checklist/pair_state_transition.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/ice_role.dart';
import 'package:ice/src/types/pair_state.dart';

/// Инициализирует состояния пар в checklist set (Frozen/Waiting).
///
/// RFC 8445
/// [§6.1.2.6](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2.6).
///
/// Spec: `docs/spec/sections/6_1_2_6_pair_states.md`.
/// Tests: `test/spec/rfc_6_1_2_6_pair_states_test.dart`.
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

/// Выбирает Waiting-пару с наивысшим pair priority.
///
/// RFC 8445
/// [§6.1.4.2](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.4.2)
/// шаг 3: highest priority, then lowest component ID.
///
/// Spec: `docs/spec/sections/6_1_4_scheduling.md`.
/// Tests: `test/spec/rfc_6_1_4_scheduling_test.dart`.
CandidatePair? pickHighestWaitingPair(Checklist checklist, IceRole localRole) {
  final waiting = <CandidatePair>[];
  for (final pair in checklist.pairs) {
    if (pair.state == PairState.waiting) {
      waiting.add(pair);
    }
  }
  return _pickByPriorityThenLowestComponent(waiting, localRole);
}

/// Unfreeze eligible Frozen пар в checklist указанного stream.
///
/// RFC 8445
/// [§6.1.4.2](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.4.2)
/// шаг 2.
///
/// Spec: `docs/spec/sections/6_1_4_scheduling.md`.
/// Tests: `test/spec/rfc_6_1_4_scheduling_test.dart`.
ChecklistSet unfreezeEligibleFrozenInChecklist({
  required ChecklistSet set,
  required String streamId,
  required IceRole localRole,
}) {
  assert(streamId.isNotEmpty);
  return unfreezeEligibleFrozenInSet(set: set, localRole: localRole);
}

/// Unfreeze Frozen foundation без Waiting/In-Progress пар в set.
///
/// RFC 8445
/// [§6.1.4.2](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.4.2).
///
/// Spec: `docs/spec/sections/6_1_4_scheduling.md`.
/// Tests: `test/spec/rfc_6_1_4_scheduling_test.dart`.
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

/// Переводит пару Waiting → In-Progress при отправке check.
///
/// RFC 8445
/// [§6.1.2.6](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2.6).
///
/// Spec: `docs/spec/sections/6_1_2_6_pair_states.md`.
/// Tests: `test/spec/rfc_6_1_2_6_pair_states_test.dart`.
ChecklistSet markPairInProgress({
  required ChecklistSet set,
  required String streamId,
  required CandidatePair target,
}) => applyPairStateTransition(
  PairStateTransition(
    set: set,
    streamId: streamId,
    target: target,
    newState: PairState.inProgress,
    expectedState: PairState.waiting,
  ),
);

/// Waiting → In-Progress при отправке connectivity check.
///
/// RFC 8445
/// [§6.1.2.6](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2.6).
///
/// Spec: `docs/spec/sections/6_1_2_6_pair_states.md`.
/// Tests: `test/spec/rfc_6_1_2_6_pair_states_test.dart`.
ChecklistSet onCheckSent({
  required ChecklistSet set,
  required String streamId,
  required CandidatePair target,
}) => applyPairStateTransition(
  PairStateTransition(
    set: set,
    streamId: streamId,
    target: target,
    newState: PairState.inProgress,
    expectedState: PairState.waiting,
  ),
);

/// Переводит пару в Succeeded без проверки предыдущего state.
///
/// RFC 8445
/// [§7.2.5.3.3](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.3.3).
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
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

/// In-Progress → Succeeded и unfreeze пар с тем же foundation.
///
/// RFC 8445
/// [§7.2.5.3.3](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.3.3).
///
/// Spec: `docs/spec/sections/7_2_5_response.md`.
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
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

/// In-Progress → Failed при неуспешном connectivity check.
///
/// RFC 8445
/// [§6.1.2.6](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2.6).
///
/// Spec: `docs/spec/sections/6_1_2_6_pair_states.md`.
/// Tests: `test/spec/rfc_6_1_2_6_pair_states_test.dart`.
ChecklistSet onCheckFailed({
  required ChecklistSet set,
  required String streamId,
  required CandidatePair target,
}) => applyPairStateTransition(
  PairStateTransition(
    set: set,
    streamId: streamId,
    target: target,
    newState: PairState.failed,
    expectedState: PairState.inProgress,
  ),
);

/// Unfreeze одну Frozen пару per foundation (Frozen → Waiting).
///
/// RFC 8445
/// [§6.1.4.2](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.4.2)
/// шаг 2.
///
/// Spec: `docs/spec/sections/6_1_4_scheduling.md`.
/// Tests: `test/spec/rfc_6_1_4_scheduling_test.dart`.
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
    if (pair.state == PairState.waiting || pair.state == PairState.inProgress) {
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
