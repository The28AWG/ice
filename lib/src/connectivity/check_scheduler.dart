import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/checklist/pair_state_machine.dart';
import 'package:ice/src/connectivity/connectivity_checker.dart';
import 'package:ice/src/connectivity/scheduled_check.dart';
import 'package:ice/src/connectivity/stun_binding_request.dart';
import 'package:ice/src/connectivity/triggered_check_queue.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/checklist_state.dart';
import 'package:ice/src/types/ice_role.dart';

export 'package:ice/src/connectivity/stun_binding_request.dart'
    show ConnectivityBindingRequest;

/// Состояние планировщика connectivity checks.
///
/// RFC 8445
/// [§6.1.4](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.4).
///
/// Spec: `docs/spec/sections/6_1_4_scheduling.md`.
final class CheckSchedulerState {
  CheckSchedulerState({
    required this.set,
    required this.triggeredQueues,
    this.checklistIndex = 0,
    this.initialCheckPerformed = false,
  });

  ChecklistSet set;
  final Map<String, TriggeredCheckQueue> triggeredQueues;
  int checklistIndex;
  bool initialCheckPerformed;
}

/// Создаёт состояние планировщика с triggered-очередями per stream.
///
/// RFC 8445
/// [§6.1.4](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.4).
///
/// Spec: `docs/spec/sections/6_1_4_scheduling.md`.
/// Tests: `test/spec/rfc_6_1_4_scheduling_test.dart`.
CheckSchedulerState createCheckSchedulerState(ChecklistSet set) {
  final streamIds = <String>[];
  for (final checklist in set.checklists) {
    streamIds.add(checklist.streamId);
  }
  return CheckSchedulerState(
    set: set,
    triggeredQueues: createTriggeredQueues(streamIds),
  );
}

/// Выбирает следующую пару для ordinary или triggered check.
///
/// RFC 8445
/// [§6.1.4.2](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.4.2):
/// round-robin по checklists, triggered queue имеет приоритет.
///
/// Spec: `docs/spec/sections/6_1_4_scheduling.md`.
/// Tests: `test/spec/rfc_6_1_4_scheduling_test.dart`.
ScheduledCheck? pickNextScheduledCheck({
  required CheckSchedulerState state,
  required IceRole localRole,
}) {
  final checklists = state.set.checklists;
  if (checklists.isEmpty) {
    return null;
  }

  final total = checklists.length;
  for (var attempt = 0; attempt < total; attempt++) {
    final index = (state.checklistIndex + attempt) % total;
    final picked = _tryPickScheduledAtIndex(
      state: state,
      index: index,
      localRole: localRole,
    );
    if (picked != null) {
      return picked;
    }
  }

  return null;
}

ScheduledCheck? _tryPickScheduledAtIndex({
  required CheckSchedulerState state,
  required int index,
  required IceRole localRole,
}) {
  final checklist = state.set.checklists[index];
  if (checklist.state != ChecklistState.running) {
    return null;
  }

  final streamId = checklist.streamId;
  final queue = state.triggeredQueues[streamId];
  if (queue == null) {
    return null;
  }

  final fromTriggered = _pickTriggeredFromChecklist(
    state: state,
    index: index,
    streamId: streamId,
    queue: queue,
  );
  if (fromTriggered != null) {
    return fromTriggered;
  }

  return _pickWaitingFromChecklist(
    state: state,
    index: index,
    streamId: streamId,
    localRole: localRole,
  );
}

/// Первый connectivity check сразу после инициализации checklist.
///
/// RFC 8445
/// [§6.1.4.2](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.4.2).
///
/// Spec: `docs/spec/sections/6_1_4_scheduling.md`.
/// Tests: `test/spec/rfc_6_1_4_scheduling_test.dart`.
ScheduledCheck? pickInitialScheduledCheck({
  required CheckSchedulerState state,
  required IceRole localRole,
}) {
  if (state.initialCheckPerformed) {
    return null;
  }
  state.checklistIndex = 0;
  final check = pickNextScheduledCheck(state: state, localRole: localRole);
  state.initialCheckPerformed = check != null;
  return check;
}

/// Выполняет scheduled check: Waiting → In-Progress и отправка STUN Binding.
///
/// RFC 8445
/// [§6.1.4](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.4):
/// state transition §6.1.2.6, STUN request §7.2.2.
///
/// Spec: `docs/spec/sections/6_1_4_scheduling.md`.
/// Tests: `test/spec/rfc_6_1_4_scheduling_test.dart`.
Future<void> performScheduledCheck({
  required CheckSchedulerState state,
  required ScheduledCheck scheduled,
  required ConnectivityChecker checker,
  required ConnectivityBindingRequest bindingRequest,
}) async {
  state.set = markPairInProgress(
    set: state.set,
    streamId: scheduled.streamId,
    target: scheduled.pair,
  );

  final updatedPair = _findPair(state.set, scheduled);
  await sendConnectivityCheck(
    checker,
    ConnectivityBindingRequest(
      pair: updatedPair ?? bindingRequest.pair,
      localRole: bindingRequest.localRole,
      localCredentials: bindingRequest.localCredentials,
      remoteCredentials: bindingRequest.remoteCredentials,
      tiebreaker: bindingRequest.tiebreaker,
      nominate: scheduled.nominate || bindingRequest.nominate,
      transactionId: bindingRequest.transactionId,
    ),
  );
}

/// Обработка Ta timer tick: pick и perform следующего check.
///
/// RFC 8445
/// [§6.1.4.2](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.4.2).
///
/// Spec: `docs/spec/sections/6_1_4_scheduling.md`.
/// Tests: `test/spec/rfc_6_1_4_scheduling_test.dart`.
Future<ScheduledCheck?> onTaTick({
  required CheckSchedulerState state,
  required IceRole localRole,
  required ConnectivityChecker checker,
  required ConnectivityBindingRequest Function(ScheduledCheck check)
  bindingRequestFor,
}) async {
  final scheduled = pickNextScheduledCheck(state: state, localRole: localRole);
  if (scheduled == null) {
    return null;
  }
  await performScheduledCheck(
    state: state,
    scheduled: scheduled,
    checker: checker,
    bindingRequest: bindingRequestFor(scheduled),
  );
  return scheduled;
}

ScheduledCheck? _pickTriggeredFromChecklist({
  required CheckSchedulerState state,
  required int index,
  required String streamId,
  required TriggeredCheckQueue queue,
}) {
  final triggered = queue.popEntry();
  if (triggered == null) {
    return null;
  }
  final total = state.set.checklists.length;
  state.checklistIndex = (index + 1) % total;
  return ScheduledCheck(
    streamId: streamId,
    pair: triggered.pair,
    fromTriggeredQueue: true,
    nominate: triggered.nominate,
    triggeredByUseCandidate: triggered.pendingControlledNomination,
  );
}

ScheduledCheck? _pickWaitingFromChecklist({
  required CheckSchedulerState state,
  required int index,
  required String streamId,
  required IceRole localRole,
}) {
  state.set = unfreezeEligibleFrozenInChecklist(
    set: state.set,
    streamId: streamId,
    localRole: localRole,
  );
  final waiting = pickHighestWaitingPair(
    state.set.checklists[index],
    localRole,
  );
  if (waiting == null) {
    return null;
  }
  final total = state.set.checklists.length;
  state.checklistIndex = (index + 1) % total;
  return ScheduledCheck(
    streamId: streamId,
    pair: waiting,
    fromTriggeredQueue: false,
  );
}

CandidatePair? _findPair(ChecklistSet set, ScheduledCheck scheduled) {
  for (final checklist in set.checklists) {
    if (checklist.streamId != scheduled.streamId) {
      continue;
    }
    for (final pair in checklist.pairs) {
      if (pair.local == scheduled.pair.local &&
          pair.remote == scheduled.pair.remote) {
        return pair;
      }
    }
  }
  return null;
}
