import 'package:ice/src/agent/agent_state_copy.dart';
import 'package:ice/src/agent/ice_agent_state.dart';
import 'package:ice/src/agent/ice_agent_state_access.dart';
import 'package:ice/src/connectivity/valid_list.dart';
import 'package:ice/src/gathering/candidate_gatherer.dart';
import 'package:ice/src/gathering/lite_gatherer.dart';
import 'package:ice/src/restart/ice_restart.dart';
import 'package:ice/src/types/candidate_pair.dart';
import 'package:ice/src/types/ice_implementation.dart';
import 'package:ice/src/types/preserved_selected_pairs.dart';

/// Опции ICE restart (§9).
final class IceAgentRestartOptions {
  const IceAgentRestartOptions({
    this.newLocalImplementation,
    this.roleConflictOccurred = false,
    this.peerRequestedRedetermination = false,
  });

  final IceImplementation? newLocalImplementation;
  final bool roleConflictOccurred;
  final bool peerRequestedRedetermination;
}

/// Результат ICE restart на уровне agent (§9).
final class IceAgentRestartResult {
  const IceAgentRestartResult({
    required this.state,
    required this.cancelledInProgress,
  });

  final IceAgentState state;
  final List<CandidatePair> cancelledInProgress;
}

/// Выполняет ICE restart: flush state, новые credentials (§9).
///
/// RFC 8445 [§9](https://datatracker.ietf.org/doc/html/rfc8445#section-9).
/// Tests: `test/spec/rfc_9_restart_test.dart`.
IceAgentRestartResult performAgentRestart({
  required IceAgentState state,
  IceAgentRestartOptions options = const IceAgentRestartOptions(),
}) {
  final outcome = performIceRestart(_restartInput(state, options));
  return IceAgentRestartResult(
    state: _stateAfterAgentRestart(
      state: state,
      outcome: outcome,
      options: options,
    ),
    cancelledInProgress: outcome.cancelledInProgress,
  );
}

IceRestartInput _restartInput(
  IceAgentState state,
  IceAgentRestartOptions options,
) {
  final streamIds = <String>[];
  for (final checklist in state.checklistSet.checklists) {
    streamIds.add(checklist.streamId);
  }
  return IceRestartInput(
    streamIds: streamIds,
    localCredentials: state.localCredentials,
    localRole: state.localRole,
    tiebreaker: state.tiebreaker,
    localImplementation: state.localImplementation,
    peerImplementation: state.peerImplementation,
    isInitiator: state.isInitiator,
    newLocalImplementation: options.newLocalImplementation,
    previousSelectedPairs: selectedPairsFromValidLists(state.validListSet),
    checklistSetBeforeRestart: state.checklistSet,
    roleConflictOccurred: options.roleConflictOccurred,
    peerRequestedRedetermination: options.peerRequestedRedetermination,
  );
}

IceAgentState _stateAfterAgentRestart({
  required IceAgentState state,
  required IceRestartOutcome outcome,
  required IceAgentRestartOptions options,
}) => copyAgentState(
  state,
  AgentStateCopy(
    lists: AgentListsCopy(
      checklistSet: outcome.checklistSet,
      validListSet: outcome.validListSet,
      triggeredQueues: outcome.triggeredQueues,
      schedulerState: outcome.schedulerState,
    ),
    session: AgentSessionCopy(
      localCredentials: outcome.newCredentials,
      localRole: outcome.localRole,
      tiebreaker: outcome.newTiebreaker,
      localImplementation:
          options.newLocalImplementation ?? state.localImplementation,
      sessionState: outcome.sessionState,
    ),
    preservedSelectedPairs: outcome.preservedSelectedPairs,
    remoteCandidatesByStream: const {},
  ),
);

/// Re-gather full local candidates после restart (§9).
///
/// RFC 8445 [§9](https://datatracker.ietf.org/doc/html/rfc8445#section-9).
/// Tests: `test/spec/rfc_9_restart_test.dart`.
Future<IceAgentState> regatherFullCandidates({
  required IceAgentState state,
  required FullGatherInput input,
}) async {
  final result = await gatherCandidates(input);
  return state.copyWith(localCandidates: result.candidates);
}

/// Re-gather lite local candidates после restart (§9).
///
/// RFC 8445 [§9](https://datatracker.ietf.org/doc/html/rfc8445#section-9).
/// Tests: `test/spec/rfc_9_restart_test.dart`.
IceAgentState regatherLiteCandidatesAfterRestart({
  required IceAgentState state,
  required LiteGatherInput input,
}) {
  final result = gatherLiteCandidates(input);
  return state.copyWith(localCandidates: result.candidates);
}

/// Restart + full re-gather в одном вызове (§9).
///
/// RFC 8445 [§9](https://datatracker.ietf.org/doc/html/rfc8445#section-9).
/// Tests: `test/spec/rfc_9_restart_test.dart`.
Future<IceAgentRestartResult> restartAndRegatherFull({
  required IceAgentState state,
  IceAgentRestartOptions options = const IceAgentRestartOptions(),
  required FullGatherInput gatherInput,
}) async {
  final restarted = performAgentRestart(state: state, options: options);
  final regathered = await regatherFullCandidates(
    state: restarted.state,
    input: gatherInput,
  );
  return IceAgentRestartResult(
    state: regathered,
    cancelledInProgress: restarted.cancelledInProgress,
  );
}

/// Сохраняет nominated пары из valid lists для ICE restart (§9.1).
///
/// RFC 8445
/// [§9.1](https://datatracker.ietf.org/doc/html/rfc8445#section-9.1).
/// Tests: `test/spec/rfc_9_restart_test.dart`.
PreservedSelectedPairs selectedPairsFromValidLists(ValidListSet validListSet) {
  final selected = <String, Map<int, CandidatePair>>{};
  for (final entry in validListSet.lists.entries) {
    final byComponent = <int, CandidatePair>{};
    for (final pair in entry.value.pairs) {
      if (pair.nominated) {
        byComponent[pair.local.componentId] = pair;
      }
    }
    if (byComponent.isNotEmpty) {
      selected[entry.key] = byComponent;
    }
  }
  return selected;
}
