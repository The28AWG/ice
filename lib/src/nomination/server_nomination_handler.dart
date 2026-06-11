import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/connectivity/triggered_check_queue.dart';
import 'package:ice/src/connectivity/valid_list.dart';
import 'package:ice/src/nomination/controlled_nomination_scope.dart';
import 'package:ice/src/nomination/ice_conclusion.dart';
import 'package:ice/src/types/candidate_pair.dart';

/// Результат controlled nomination на сервере (§7.3.1.5, §8.1.2).
final class ControlledNominationOutcome {
  const ControlledNominationOutcome({
    required this.checklistSet,
    required this.validListSet,
    required this.triggeredQueues,
    this.cancelledInProgress = const [],
  });

  final ChecklistSet checklistSet;
  final ValidListSet validListSet;
  final Map<String, TriggeredCheckQueue> triggeredQueues;
  final List<CandidatePair> cancelledInProgress;
}

/// Находит valid pair для checklist pair (§7.3.1.5).
CandidatePair? findValidPairForNomination({
  required ValidList validList,
  required CandidatePair checklistPair,
}) {
  for (final pair in validList.pairs) {
    if (pair.local == checklistPair.local &&
        pair.remote == checklistPair.remote) {
      return pair;
    }
  }
  return null;
}

/// USE-CANDIDATE + pair Succeeded → nominated на valid list (§7.3.1.5).
ControlledNominationOutcome? applyImmediateControlledNomination(
  ControlledNominationScope scope,
  CandidatePair checklistPair,
) {
  final list = scope.validListSet.validListFor(scope.streamId);
  final validPair = findValidPairForNomination(
    validList: list,
    checklistPair: checklistPair,
  );
  if (validPair == null || validPair.nominated) {
    return null;
  }
  return finalizeControlledNomination(scope, validPair);
}

/// Nominated flag + ICE conclusion для component (§7.3.1.5, §8.1.2).
ControlledNominationOutcome finalizeControlledNomination(
  ControlledNominationScope scope,
  CandidatePair validPair,
) {
  final list = scope.validListSet.validListFor(scope.streamId);
  final validSet = scope.validListSet.withValidList(
    scope.streamId,
    list.markPairNominated(validPair),
  );

  final cleanup = onPairNominated(
    checklistSet: scope.checklistSet,
    triggeredQueues: scope.triggeredQueues,
    streamId: scope.streamId,
    componentId: validPair.local.componentId,
  );

  final concluded = concludeChecklistSet(
    checklistSet: cleanup.checklistSet,
    validListSet: validSet,
  );

  return ControlledNominationOutcome(
    checklistSet: concluded,
    validListSet: validSet,
    triggeredQueues: cleanup.triggeredQueues,
    cancelledInProgress: cleanup.cancelledInProgress,
  );
}
