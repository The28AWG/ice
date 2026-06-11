import 'package:ice/src/checklist/checklist.dart';
import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/checklist/checklist_state_machine.dart';
import 'package:ice/src/checklist/pair_priority.dart';
import 'package:ice/src/connectivity/triggered_check_queue.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/candidate_type.dart';
import 'package:ice/src/types/ice_role.dart';
import 'package:ice/src/types/pair_state.dart';
import 'package:ice/src/types/transport_address.dart';

/// Планирование triggered check при приёме STUN Binding request.
///
/// RFC 8445
/// [§7.3.1.4](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3.1.4).
///
/// Spec: `docs/spec/sections/7_3_1_4_triggered_checks.md`.
final class TriggeredCheckSchedule {
  const TriggeredCheckSchedule({
    required this.checklistSet,
    required this.streamId,
    required this.pair,
    required this.localRole,
    required this.queue,
    this.pendingControlledNomination = false,
  });

  final ChecklistSet checklistSet;
  final String streamId;
  final CandidatePair pair;
  final IceRole localRole;
  final TriggeredCheckQueue queue;
  final bool pendingControlledNomination;
}

/// Контекст обработки существующей пары при triggered check.
///
/// RFC 8445
/// [§7.3.1.4](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3.1.4).
///
/// Spec: `docs/spec/sections/7_3_1_4_triggered_checks.md`.
final class TriggeredExistingPairContext {
  const TriggeredExistingPairContext({
    required this.checklistSet,
    required this.streamId,
    required this.pair,
    required this.queue,
    this.pendingControlledNomination = false,
  });

  final ChecklistSet checklistSet;
  final String streamId;
  final CandidatePair pair;
  final TriggeredCheckQueue queue;
  final bool pendingControlledNomination;
}

/// Результат triggered-check scheduling.
///
/// RFC 8445
/// [§7.3.1.4](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3.1.4).
///
/// Spec: `docs/spec/sections/7_3_1_4_triggered_checks.md`.
final class TriggeredCheckOutcome {
  const TriggeredCheckOutcome({
    required this.checklistSet,
    this.enqueuedPair,
    this.cancelInProgress = false,
    this.nothingToDo = false,
  });

  final ChecklistSet checklistSet;
  final CandidatePair? enqueuedPair;
  final bool cancelInProgress;
  final bool nothingToDo;
}

/// Строит candidate pair для triggered check по адресу приёма.
///
/// RFC 8445
/// [§7.3.1.4](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3.1.4).
///
/// Spec: `docs/spec/sections/7_3_1_4_triggered_checks.md`.
/// Tests: `test/spec/rfc_7_3_1_4_triggered_checks_test.dart`.
CandidatePair? constructTriggeredPair({
  required List<Candidate> localCandidates,
  required Candidate remoteCandidate,
  required TransportAddress receivedOn,
  required bool viaRelay,
}) {
  final local = findLocalCandidateForReceived(
    localCandidates: localCandidates,
    receivedOn: receivedOn,
    viaRelay: viaRelay,
  );
  if (local == null) {
    return null;
  }
  return CandidatePair(local: local, remote: remoteCandidate);
}

/// Находит local candidate (host/relay, never srflx/prflx) по адресу приёма.
///
/// RFC 8445
/// [§7.3.1.4](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3.1.4).
///
/// Spec: `docs/spec/sections/7_3_1_4_triggered_checks.md`.
/// Tests: `test/spec/rfc_7_3_1_4_triggered_checks_test.dart`.
Candidate? findLocalCandidateForReceived({
  required List<Candidate> localCandidates,
  required TransportAddress receivedOn,
  required bool viaRelay,
}) {
  for (final candidate in localCandidates) {
    if (candidate.type == CandidateType.serverReflexive ||
        candidate.type == CandidateType.peerReflexive) {
      continue;
    }
    if (viaRelay) {
      if (candidate.type != CandidateType.relayed) {
        continue;
      }
    } else if (candidate.type == CandidateType.relayed) {
      continue;
    }
    if (candidate.base == receivedOn || candidate.address == receivedOn) {
      return candidate;
    }
  }
  return null;
}

/// Планирует triggered check по state пары и enqueue в triggered queue.
///
/// RFC 8445
/// [§7.3.1.4](https://datatracker.ietf.org/doc/html/rfc8445#section-7.3.1.4).
///
/// Spec: `docs/spec/sections/7_3_1_4_triggered_checks.md`.
/// Tests: `test/spec/rfc_7_3_1_4_triggered_checks_test.dart`.
TriggeredCheckOutcome scheduleTriggeredCheck(TriggeredCheckSchedule schedule) {
  final checklistIndex = schedule.checklistSet.checklists.indexWhere(
    (c) => c.streamId == schedule.streamId,
  );
  if (checklistIndex < 0) {
    return _enqueueNewChecklistPair(schedule);
  }

  final checklist = schedule.checklistSet.checklists[checklistIndex];
  final existing = _findPairInChecklist(checklist, schedule.pair);
  if (existing == null) {
    return _enqueueIntoExistingChecklist(schedule);
  }

  return _handleExistingPair(
    TriggeredExistingPairContext(
      checklistSet: schedule.checklistSet,
      streamId: schedule.streamId,
      pair: existing,
      queue: schedule.queue,
      pendingControlledNomination: schedule.pendingControlledNomination,
    ),
  );
}

TriggeredCheckOutcome _enqueueNewChecklistPair(
  TriggeredCheckSchedule schedule,
) {
  final waiting = schedule.pair.copyWith(state: PairState.waiting);
  final inserted = _insertPairIntoNewChecklist(
    set: schedule.checklistSet,
    streamId: schedule.streamId,
    pair: waiting,
  );
  schedule.queue.enqueue(
    waiting,
    pendingControlledNomination: schedule.pendingControlledNomination,
  );
  return TriggeredCheckOutcome(
    checklistSet: inserted,
    enqueuedPair: schedule.pair,
  );
}

TriggeredCheckOutcome _enqueueIntoExistingChecklist(
  TriggeredCheckSchedule schedule,
) {
  final waiting = schedule.pair.copyWith(state: PairState.waiting);
  final inserted = _insertPairIntoChecklist(
    checklistSet: schedule.checklistSet,
    streamId: schedule.streamId,
    pair: waiting,
    localRole: schedule.localRole,
  );
  schedule.queue.enqueue(
    waiting,
    pendingControlledNomination: schedule.pendingControlledNomination,
  );
  return TriggeredCheckOutcome(
    checklistSet: inserted,
    enqueuedPair: schedule.pair,
  );
}

TriggeredCheckOutcome _handleExistingPair(TriggeredExistingPairContext ctx) {
  if (ctx.pair.state == PairState.succeeded) {
    return TriggeredCheckOutcome(
      checklistSet: ctx.checklistSet,
      nothingToDo: true,
    );
  }

  final waiting = ctx.pair.copyWith(state: PairState.waiting);
  if (ctx.pair.state == PairState.inProgress) {
    final updated = _replacePair(
      set: ctx.checklistSet,
      streamId: ctx.streamId,
      target: ctx.pair,
      replacement: waiting,
    );
    ctx.queue.enqueue(
      waiting,
      pendingControlledNomination: ctx.pendingControlledNomination,
    );
    return TriggeredCheckOutcome(
      checklistSet: updated,
      enqueuedPair: waiting,
      cancelInProgress: true,
    );
  }

  final updated = _replacePairReevalIfFailed(
    set: ctx.checklistSet,
    streamId: ctx.streamId,
    target: ctx.pair,
    replacement: waiting,
  );
  ctx.queue.enqueue(
    waiting,
    pendingControlledNomination: ctx.pendingControlledNomination,
  );
  return TriggeredCheckOutcome(checklistSet: updated, enqueuedPair: waiting);
}

ChecklistSet _insertPairIntoChecklist({
  required ChecklistSet checklistSet,
  required String streamId,
  required CandidatePair pair,
  required IceRole localRole,
}) {
  final checklists = checklistSet.checklists.map((checklist) {
    if (checklist.streamId != streamId) {
      return checklist;
    }
    final pairs = orderPairsByPriority(
      pairs: [...checklist.pairs, pair],
      localRole: localRole,
    );
    return checklist.copyWith(pairs: pairs);
  }).toList();
  return ChecklistSet(checklists: checklists);
}

ChecklistSet _insertPairIntoNewChecklist({
  required ChecklistSet set,
  required String streamId,
  required CandidatePair pair,
}) {
  final checklists = [
    ...set.checklists,
    Checklist(streamId: streamId, pairs: [pair]),
  ];
  return ChecklistSet(checklists: checklists);
}

CandidatePair? _findPairInChecklist(Checklist checklist, CandidatePair target) {
  for (final pair in checklist.pairs) {
    if (pair.local == target.local && pair.remote == target.remote) {
      return pair;
    }
  }
  return null;
}

ChecklistSet _replacePair({
  required ChecklistSet set,
  required String streamId,
  required CandidatePair target,
  required CandidatePair replacement,
}) {
  final checklists = set.checklists.map((checklist) {
    if (checklist.streamId != streamId) {
      return checklist;
    }
    final pairs = checklist.pairs.map((pair) {
      if (pair.local == target.local && pair.remote == target.remote) {
        return replacement;
      }
      return pair;
    }).toList();
    return checklist.copyWith(pairs: pairs);
  }).toList();
  return ChecklistSet(checklists: checklists);
}

ChecklistSet _replacePairReevalIfFailed({
  required ChecklistSet set,
  required String streamId,
  required CandidatePair target,
  required CandidatePair replacement,
}) {
  var updated = _replacePair(
    set: set,
    streamId: streamId,
    target: target,
    replacement: replacement,
  );
  if (target.state != PairState.failed) {
    return updated;
  }
  final checklists = updated.checklists.map((checklist) {
    if (checklist.streamId != streamId) {
      return checklist;
    }
    return updateChecklistState(checklist);
  }).toList();
  return ChecklistSet(checklists: checklists);
}
