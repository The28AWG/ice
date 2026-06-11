import 'package:ice/src/agent/agent_state_copy.dart';
import 'package:ice/src/agent/ice_agent_lists_state.dart';
import 'package:ice/src/agent/ice_agent_state.dart';
import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/connectivity/check_scheduler.dart';
import 'package:ice/src/connectivity/triggered_check_queue.dart';
import 'package:ice/src/connectivity/valid_list.dart';

/// Доступ к lists-полям без coupling на [IceAgentState].
extension IceAgentStateAccess on IceAgentState {
  ChecklistSet get checklistSet => lists.checklistSet;
  ValidListSet get validListSet => lists.validListSet;
  CheckSchedulerState get schedulerState => lists.schedulerState;
  Map<String, TriggeredCheckQueue> get triggeredQueues => lists.triggeredQueues;
}

/// Применяет [AgentStateCopy] к состоянию agent (§6).
///
/// RFC 8445
/// [§6.1](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1).
IceAgentState copyAgentState(IceAgentState state, AgentStateCopy patch) =>
    state.copyWith(
      lists: patch.lists == null ? null : _copyLists(state.lists, patch.lists!),
      localCredentials: patch.session?.localCredentials,
      localRole: patch.session?.localRole,
      tiebreaker: patch.session?.tiebreaker,
      localImplementation: patch.session?.localImplementation,
      peerImplementation: patch.session?.peerImplementation,
      isInitiator: patch.session?.isInitiator,
      sessionState: patch.session?.sessionState,
      localCandidates: patch.localCandidates,
      remoteCandidatesByStream: patch.remoteCandidatesByStream,
      preservedSelectedPairs: patch.preservedSelectedPairs,
    );

IceAgentListsState _copyLists(IceAgentListsState lists, AgentListsCopy patch) {
  if (patch.checklistSet == null &&
      patch.validListSet == null &&
      patch.schedulerState == null &&
      patch.triggeredQueues == null) {
    return lists;
  }

  final nextScheduler =
      patch.schedulerState ??
      (patch.triggeredQueues == null
          ? lists.schedulerState
          : CheckSchedulerState(
              set: patch.checklistSet ?? lists.checklistSet,
              triggeredQueues: patch.triggeredQueues!,
              checklistIndex: lists.schedulerState.checklistIndex,
              initialCheckPerformed: lists.schedulerState.initialCheckPerformed,
            ));

  return lists.copyWith(
    checklistSet: patch.checklistSet,
    validListSet: patch.validListSet,
    schedulerState: nextScheduler,
  );
}
