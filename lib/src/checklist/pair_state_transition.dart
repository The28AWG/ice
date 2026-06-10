import 'package:ice/src/checklist/checklist.dart';
import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/pair_state.dart';

/// Переход состояния пары в checklist set (§6.1.2.6).
final class PairStateTransition {
  const PairStateTransition({
    required this.set,
    required this.streamId,
    required this.target,
    required this.newState,
    this.expectedState,
  });

  final ChecklistSet set;
  final String streamId;
  final CandidatePair target;
  final PairState newState;
  final PairState? expectedState;
}

/// Применяет [PairStateTransition] к checklist set.
ChecklistSet applyPairStateTransition(PairStateTransition transition) {
  final checklists = <Checklist>[];
  for (final checklist in transition.set.checklists) {
    if (checklist.streamId != transition.streamId) {
      checklists.add(checklist);
      continue;
    }
    checklists.add(
      checklist.copyWith(
        pairs: _transitionPairs(checklist.pairs, transition),
      ),
    );
  }
  return ChecklistSet(checklists: checklists);
}

List<CandidatePair> _transitionPairs(
  List<CandidatePair> pairs,
  PairStateTransition transition,
) {
  final result = <CandidatePair>[];
  for (final pair in pairs) {
    if (pair.local != transition.target.local ||
        pair.remote != transition.target.remote) {
      result.add(pair);
      continue;
    }
    if (pair.state == PairState.failed) {
      result.add(pair);
      continue;
    }
    if (pair.state == PairState.succeeded &&
        transition.newState != PairState.succeeded) {
      result.add(pair);
      continue;
    }
    if (transition.expectedState != null &&
        pair.state != transition.expectedState) {
      result.add(pair);
      continue;
    }
    result.add(pair.copyWith(state: transition.newState));
  }
  return result;
}
