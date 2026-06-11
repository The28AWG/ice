import 'package:ice/src/agent/ice_session_state_machine.dart';
import 'package:ice/src/checklist/checklist.dart';
import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/connectivity/triggered_check_queue.dart';
import 'package:ice/src/connectivity/valid_list.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/checklist_state.dart';
import 'package:ice/src/types/ice_session_state.dart';
import 'package:ice/src/types/pair_state.dart';

/// Результат cleanup checklist после nomination.
///
/// RFC 8445
/// [§8.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-8.1.2).
///
/// Spec: `docs/spec/sections/8_1_nominating.md`.
/// Tests: `test/spec/rfc_8_1_nominating_test.dart`.
final class NominationCleanupOutcome {
  /// Создаёт outcome cleanup после nomination.
  const NominationCleanupOutcome({
    required this.checklistSet,
    required this.triggeredQueues,
    this.cancelledInProgress = const [],
  });

  /// Обновлённый checklist set.
  final ChecklistSet checklistSet;

  /// Triggered check queues per stream.
  final Map<String, TriggeredCheckQueue> triggeredQueues;

  /// In-Progress пары, отменённые при nomination.
  final List<CandidatePair> cancelledInProgress;
}

/// Удаляет пары component из checklist и triggered queue.
///
/// RFC 8445
/// [§8.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-8.1.2).
///
/// Spec: `docs/spec/sections/8_1_nominating.md`.
/// Tests: `test/spec/rfc_8_1_nominating_test.dart`.
NominationCleanupOutcome onPairNominated({
  required ChecklistSet checklistSet,
  required Map<String, TriggeredCheckQueue> triggeredQueues,
  required String streamId,
  required int componentId,
}) {
  final cancelled = <CandidatePair>[];
  final checklists = checklistSet.checklists.map((checklist) {
    if (checklist.streamId != streamId) {
      return checklist;
    }
    final kept = <CandidatePair>[];
    for (final pair in checklist.pairs) {
      if (pair.local.componentId == componentId) {
        if (pair.state == PairState.inProgress) {
          cancelled.add(pair);
        }
        continue;
      }
      kept.add(pair);
    }
    return checklist.copyWith(pairs: kept);
  }).toList();

  final queue = triggeredQueues[streamId];
  queue?.removePairsForComponent(componentId);

  return NominationCleanupOutcome(
    checklistSet: ChecklistSet(checklists: checklists),
    triggeredQueues: triggeredQueues,
    cancelledInProgress: cancelled,
  );
}

/// Завершает checklist когда все components nominated.
///
/// RFC 8445
/// [§8.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-8.1.2).
///
/// Spec: `docs/spec/sections/8_1_nominating.md`.
/// Tests: `test/spec/rfc_8_1_nominating_test.dart`.
Checklist concludeChecklistIfNominated({
  required Checklist checklist,
  required ValidList validList,
}) {
  if (checklist.state != ChecklistState.running) {
    return checklist;
  }

  final components = _componentIds(checklist, validList);
  for (final componentId in components) {
    if (!validList.hasNominatedForComponent(componentId)) {
      return checklist;
    }
  }

  return checklist.copyWith(state: ChecklistState.completed);
}

/// Применяет conclude ко всем checklists в set.
///
/// RFC 8445
/// [§8.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-8.1.2).
///
/// Tests: `test/spec/rfc_8_1_nominating_test.dart`.
ChecklistSet concludeChecklistSet({
  required ChecklistSet checklistSet,
  required ValidListSet validListSet,
}) {
  final checklists = <Checklist>[];
  for (final checklist in checklistSet.checklists) {
    final validList = validListSet.validListFor(checklist.streamId);
    checklists.add(
      concludeChecklistIfNominated(checklist: checklist, validList: validList),
    );
  }
  return ChecklistSet(checklists: checklists);
}

/// Вычисляет ICE session state после nomination.
///
/// RFC 8445
/// [§8.1.2](https://datatracker.ietf.org/doc/html/rfc8445#section-8.1.2).
///
/// Tests: `test/spec/rfc_8_1_nominating_test.dart`.
IceSessionState computeSessionStateAfterNomination(ChecklistSet set) =>
    computeIceSessionState(set);

Set<int> _componentIds(Checklist checklist, ValidList validList) {
  final ids = validList.componentIds();
  if (ids.isNotEmpty) {
    return ids;
  }
  final fromChecklist = <int>{};
  for (final pair in checklist.pairs) {
    fromChecklist.add(pair.local.componentId);
  }
  return fromChecklist;
}
