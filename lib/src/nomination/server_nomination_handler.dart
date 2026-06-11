import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/connectivity/triggered_check_queue.dart';
import 'package:ice/src/connectivity/valid_list.dart';
import 'package:ice/src/nomination/controlled_nomination_scope.dart';
import 'package:ice/src/nomination/ice_conclusion.dart';
import 'package:ice/src/types/candidate_pair.dart';

/// Результат controlled nomination на STUN server.
///
/// RFC 8445
/// [§7.3.1.5](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3.1.5),
/// [§8.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-8.1.2).
final class ControlledNominationOutcome {
  /// Создаёт outcome controlled nomination.
  const ControlledNominationOutcome({
    required this.checklistSet,
    required this.validListSet,
    required this.triggeredQueues,
    this.cancelledInProgress = const [],
  });

  /// Обновлённый checklist set.
  final ChecklistSet checklistSet;

  /// Обновлённый valid list set.
  final ValidListSet validListSet;

  /// Triggered check queues.
  final Map<String, TriggeredCheckQueue> triggeredQueues;

  /// Отменённые In-Progress пары.
  final List<CandidatePair> cancelledInProgress;
}

/// Находит valid pair, соответствующий checklist pair.
///
/// RFC 8445
/// [§7.3.1.5](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3.1.5).
///
/// Spec: `docs/spec/sections/8_1_nominating.md`.
/// Tests: `test/spec/rfc_8_1_nominating_test.dart`.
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

/// USE-CANDIDATE + pair Succeeded → nominated на valid list.
///
/// RFC 8445
/// [§7.3.1.5](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3.1.5).
///
/// Spec: `docs/spec/sections/8_1_nominating.md`.
/// Tests: `test/spec/rfc_8_1_nominating_test.dart`.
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

/// Nominated flag + ICE conclusion для component.
///
/// RFC 8445
/// [§7.3.1.5](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3.1.5),
/// [§8.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-8.1.2).
///
/// Spec: `docs/spec/sections/8_1_nominating.md`.
/// Tests: `test/spec/rfc_8_1_nominating_test.dart`.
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
