import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/pair_state.dart';

/// Пара уже в Succeeded на checklist stream (§7.3.1.4).
bool pairAlreadySucceededInChecklist({
  required ChecklistSet checklistSet,
  required String streamId,
  required CandidatePair pair,
}) {
  for (final checklist in checklistSet.checklists) {
    if (checklist.streamId != streamId) {
      continue;
    }
    for (final existing in checklist.pairs) {
      if (existing.local == pair.local &&
          existing.remote == pair.remote &&
          existing.state == PairState.succeeded) {
        return true;
      }
    }
  }
  return false;
}
