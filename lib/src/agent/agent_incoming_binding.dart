import 'package:ice/src/agent/agent_state_copy.dart';
import 'package:ice/src/agent/ice_agent_state.dart';
import 'package:ice/src/agent/ice_agent_state_access.dart';
import 'package:ice/src/agent/ice_session_state_machine.dart';
import 'package:ice/src/checklist/pair_priority.dart';
import 'package:ice/src/connectivity/connectivity_checker.dart';
import 'package:ice/src/connectivity/stun_binding_response_send.dart';
import 'package:ice/src/connectivity/stun_send_request.dart';
import 'package:ice/src/connectivity/stun_server_handler.dart';
import 'package:ice/src/connectivity/stun_server_state.dart';
import 'package:ice/src/nomination/lite_ice_conclusion.dart';
import 'package:ice/src/types/candidate.dart';

/// Результат обработки входящего Binding request.
final class IceAgentIncomingBindingResult {
  const IceAgentIncomingBindingResult({
    required this.state,
    required this.responseSend,
    this.liteConclusion,
  });

  final IceAgentState state;
  final StunSendRequest responseSend;
  final LiteConclusionOutcome? liteConclusion;
}

/// Обрабатывает входящий Binding request (§7.3).
IceAgentIncomingBindingResult? handleAgentIncomingBinding({
  required IceAgentState state,
  required IncomingBindingContext context,
  ConnectivityChecker? checker,
  BindingResponseDscpProvider? dscpForResponse,
}) {
  final outcome = handleIncomingBindingRequest(
    context: context,
    state: _serverState(state, context.streamId),
  );
  if (outcome == null) {
    return null;
  }

  _cancelInProgressChecks(checker, context.streamId, outcome);
  final next = _applyIncomingServerOutcome(state, context, outcome);
  final responseSend = _buildIncomingResponseSend(
    context: context,
    outcome: outcome,
    dscpForResponse: dscpForResponse,
  );

  return IceAgentIncomingBindingResult(
    state: next,
    responseSend: responseSend,
    liteConclusion: outcome.liteConclusion,
  );
}

StunServerState _serverState(IceAgentState state, String streamId) {
  final remote = state.remoteCandidatesByStream[streamId] ?? const [];
  return StunServerState(
    checklistSet: state.checklistSet,
    triggeredQueues: state.triggeredQueues,
    localCandidates: state.localCandidates,
    remoteCandidates: remote,
    validListSet: state.validListSet,
  );
}

void _cancelInProgressChecks(
  ConnectivityChecker? checker,
  String streamId,
  StunServerBindingOutcome outcome,
) {
  if (checker == null) {
    return;
  }
  for (final pair in outcome.cancelledInProgressPairs) {
    cancelInProgressCheck(checker, streamId: streamId, pair: pair);
  }
}

IceAgentState _applyIncomingServerOutcome(
  IceAgentState state,
  IncomingBindingContext context,
  StunServerBindingOutcome outcome,
) {
  var next = _incomingBindingBaseState(state, outcome);
  if (outcome.newRemoteCandidates.isNotEmpty) {
    next = _mergeRemoteCandidates(
      next,
      context.streamId,
      outcome.newRemoteCandidates,
    );
  }
  return _syncIncomingBindingScheduler(next, outcome);
}

IceAgentState _incomingBindingBaseState(
  IceAgentState state,
  StunServerBindingOutcome outcome,
) {
  final newRole = outcome.newLocalRole ?? state.localRole;
  var checklistSet = outcome.state.checklistSet;
  if (outcome.newLocalRole != null) {
    checklistSet = resortChecklistSetForRole(
      set: checklistSet,
      localRole: newRole,
    );
  }
  return copyAgentState(
    state,
    AgentStateCopy(
      lists: AgentListsCopy(
        checklistSet: checklistSet,
        validListSet: outcome.state.validListSet,
        triggeredQueues: outcome.state.triggeredQueues,
      ),
      session: AgentSessionCopy(
        localRole: newRole,
        tiebreaker: outcome.newTiebreaker ?? state.tiebreaker,
        sessionState: computeIceSessionState(checklistSet),
      ),
    ),
  );
}

IceAgentState _syncIncomingBindingScheduler(
  IceAgentState state,
  StunServerBindingOutcome outcome,
) {
  final scheduler = state.schedulerState..set = outcome.state.checklistSet;
  return copyAgentState(
    state,
    AgentStateCopy(lists: AgentListsCopy(schedulerState: scheduler)),
  );
}

StunSendRequest _buildIncomingResponseSend({
  required IncomingBindingContext context,
  required StunServerBindingOutcome outcome,
  BindingResponseDscpProvider? dscpForResponse,
}) {
  final dscp = context.responseDscp ?? dscpForResponse?.call(context);
  return buildBindingResponseSendRequest(
    packet: outcome.responsePacket,
    from: context.receivedOn,
    to: context.sourceAddress,
    dscp: dscp,
  );
}

IceAgentState _mergeRemoteCandidates(
  IceAgentState state,
  String streamId,
  List<Candidate> incoming,
) {
  final existing = state.remoteCandidatesByStream[streamId] ?? const [];
  final merged = List<Candidate>.of(existing);
  for (final candidate in incoming) {
    if (!_containsCandidate(merged, candidate)) {
      merged.add(candidate);
    }
  }
  final map = Map<String, List<Candidate>>.of(state.remoteCandidatesByStream);
  map[streamId] = merged;
  return state.copyWith(remoteCandidatesByStream: map);
}

bool _containsCandidate(List<Candidate> list, Candidate target) {
  for (final candidate in list) {
    if (candidate == target) {
      return true;
    }
  }
  return false;
}
