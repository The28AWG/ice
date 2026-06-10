import 'package:ice/src/agent/agent_state_copy.dart';
import 'package:ice/src/agent/ice_agent_state.dart';
import 'package:ice/src/agent/ice_agent_state_access.dart';
import 'package:ice/src/agent/ice_session_state_machine.dart';
import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/checklist/pair_priority.dart';
import 'package:ice/src/connectivity/binding_response_context.dart';
import 'package:ice/src/connectivity/triggered_check_queue.dart';
import 'package:ice/src/connectivity/valid_list.dart';
import 'package:ice/src/nomination/controlled_nomination_scope.dart';
import 'package:ice/src/nomination/server_nomination_handler.dart';
import 'package:ice/src/types/candidate.dart';
import 'package:ice/src/types/ice_role.dart';

/// Применяет [BindingResponseOutcome] к agent state (§7.2.5).
IceAgentState applyBindingOutcomeToAgent({
  required IceAgentState state,
  required BindingResponseOutcome outcome,
}) {
  final roleUpdate = _resolveRoleUpdate(state, outcome);
  final triggeredQueues = Map<String, TriggeredCheckQueue>.of(
    state.triggeredQueues,
  );
  _enqueueTriggeredIfNeeded(queues: triggeredQueues, outcome: outcome);

  final lists = _applyNominationIfNeeded(
    outcome: outcome,
    checklistSet: _checklistAfterRoleChange(
      state: state,
      outcome: outcome,
      role: roleUpdate.role,
    ),
    validListSet: outcome.validListSet,
    triggeredQueues: triggeredQueues,
  );

  return _stateAfterBindingOutcome((
    state: state,
    outcome: outcome,
    roleUpdate: roleUpdate,
    lists: lists,
    triggeredQueues: triggeredQueues,
  ));
}

typedef _BindingOutcomeApply = ({
  IceAgentState state,
  BindingResponseOutcome outcome,
  ({IceRole role, int tiebreaker}) roleUpdate,
  ({ChecklistSet checklistSet, ValidListSet validListSet}) lists,
  Map<String, TriggeredCheckQueue> triggeredQueues,
});

IceAgentState _stateAfterBindingOutcome(_BindingOutcomeApply input) {
  final scheduler = input.state.schedulerState..set = input.lists.checklistSet;
  return copyAgentState(
    input.state,
    AgentStateCopy(
      lists: AgentListsCopy(
        checklistSet: input.lists.checklistSet,
        validListSet: input.lists.validListSet,
        triggeredQueues: input.triggeredQueues,
        schedulerState: scheduler,
      ),
      session: AgentSessionCopy(
        localRole: input.roleUpdate.role,
        tiebreaker: input.roleUpdate.tiebreaker,
        sessionState: computeIceSessionState(input.lists.checklistSet),
      ),
      localCandidates: _mergeLocalCandidates(input.state, input.outcome),
    ),
  );
}

List<Candidate> _mergeLocalCandidates(
  IceAgentState state,
  BindingResponseOutcome outcome,
) =>
    outcome.newLocalCandidates.isEmpty
        ? state.localCandidates
        : [...state.localCandidates, ...outcome.newLocalCandidates];

ChecklistSet _checklistAfterRoleChange({
  required IceAgentState state,
  required BindingResponseOutcome outcome,
  required IceRole role,
}) {
  if (role == state.localRole) {
    return outcome.checklistSet;
  }
  return resortChecklistSetForRole(set: outcome.checklistSet, localRole: role);
}

({ChecklistSet checklistSet, ValidListSet validListSet}) _applyNominationIfNeeded({
  required BindingResponseOutcome outcome,
  required ChecklistSet checklistSet,
  required ValidListSet validListSet,
  required Map<String, TriggeredCheckQueue> triggeredQueues,
}) {
  final nominated = outcome.nominatedComponent;
  if (nominated == null) {
    return (checklistSet: checklistSet, validListSet: validListSet);
  }
  final finalized = finalizeControlledNomination(
    ControlledNominationScope(
      checklistSet: checklistSet,
      validListSet: validListSet,
      triggeredQueues: triggeredQueues,
      streamId: nominated.streamId,
    ),
    nominated.validPair,
  );
  return (
    checklistSet: finalized.checklistSet,
    validListSet: finalized.validListSet,
  );
}

({IceRole role, int tiebreaker}) _resolveRoleUpdate(
  IceAgentState state,
  BindingResponseOutcome outcome,
) {
  final conflict = outcome.roleConflict;
  if (conflict == null) {
    return (role: state.localRole, tiebreaker: state.tiebreaker);
  }
  return (role: conflict.newRole, tiebreaker: conflict.newTiebreaker);
}

void _enqueueTriggeredIfNeeded({
  required Map<String, TriggeredCheckQueue> queues,
  required BindingResponseOutcome outcome,
}) {
  final conflict = outcome.roleConflict;
  final pair = outcome.triggeredPair ?? conflict?.triggeredPair;
  final streamId = outcome.triggeredStreamId ?? conflict?.streamId;
  if (pair == null || streamId == null) {
    return;
  }
  queues.putIfAbsent(streamId, TriggeredCheckQueue.new).enqueue(pair);
}
