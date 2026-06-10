import 'package:ice/src/checklist/checklist.dart';
import 'package:ice/src/checklist/pair_foundation.dart';
import 'package:ice/src/checklist/pair_priority.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/checklist_state.dart';
import 'package:ice/src/types/ice_role.dart';
import 'package:ice/src/types/pair_state.dart';

/// Замораживает все пары checklist (§6.1.2.6 R1).
List<CandidatePair> freezeChecklistPairs(List<CandidatePair> pairs) {
  final frozen = <CandidatePair>[];
  for (final pair in pairs) {
    frozen.add(pair.copyWith(state: PairState.frozen));
  }
  return frozen;
}

/// Unfreeze highest-priority pair per foundation (§6.1.2.6 Table 1).
void unfreezeInitialFoundations({
  required List<CandidatePair> pairs,
  required IceRole localRole,
  required Set<String> waitingFoundations,
}) {
  final byFoundation = <String, List<CandidatePair>>{};
  for (final pair in pairs) {
    final foundation = computePairFoundation(pair);
    byFoundation.putIfAbsent(foundation, () => []).add(pair);
  }

  for (final entry in byFoundation.entries) {
    final foundation = entry.key;
    if (waitingFoundations.contains(foundation)) {
      continue;
    }
    final pick = pickPairForUnfreeze(entry.value, localRole);
    if (pick == null) {
      continue;
    }
    waitingFoundations.add(foundation);
    for (var i = 0; i < pairs.length; i++) {
      if (_samePair(pairs[i], pick)) {
        pairs[i] = pairs[i].copyWith(state: PairState.waiting);
        break;
      }
    }
  }
}

Checklist initChecklistPairStates({
  required Checklist checklist,
  required IceRole localRole,
  required Set<String> waitingFoundations,
}) {
  final pairs = freezeChecklistPairs(checklist.pairs);
  unfreezeInitialFoundations(
    pairs: pairs,
    localRole: localRole,
    waitingFoundations: waitingFoundations,
  );
  return checklist.copyWith(
    pairs: pairs,
    state: ChecklistState.running,
  );
}

CandidatePair? pickPairForUnfreeze(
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
    if (pair.local.componentId < best.local.componentId) {
      best = pair;
      continue;
    }
    if (pair.local.componentId > best.local.componentId) {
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
    }
  }
  return best;
}

bool _samePair(CandidatePair a, CandidatePair b) =>
    a.local == b.local && a.remote == b.remote;
