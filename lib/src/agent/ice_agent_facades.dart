import 'package:ice/src/agent/ice_agent_bootstrap.dart';
import 'package:ice/src/agent/ice_agent_connectivity.dart';
import 'package:ice/src/agent/ice_agent_data.dart';
import 'package:ice/src/agent/ice_agent_lifecycle.dart';
import 'package:ice/src/agent/ice_agent_restart.dart';
import 'package:ice/src/agent/ice_agent_state.dart';
import 'package:ice/src/agent/ice_agent_ta.dart';
import 'package:ice/src/checklist/checklist_set.dart';
import 'package:ice/src/connectivity/connectivity_checker.dart';
import 'package:ice/src/connectivity/connectivity_rto_tracker.dart';
import 'package:ice/src/connectivity/pending_check_correlation.dart';
import 'package:ice/src/connectivity/pending_connectivity_check.dart';
import 'package:ice/src/connectivity/scheduled_check.dart';
import 'package:ice/src/connectivity/stun_server_binding.dart';
import 'package:ice/src/gathering/candidate_gatherer.dart';
import 'package:ice/src/gathering/lite_gatherer.dart';
import 'package:ice/src/keepalive/keepalive_manager.dart';
import 'package:ice/src/keepalive/keepalive_tick.dart';
import 'package:ice/src/transport/data_sender.dart';
import 'package:ice/src/types/candidate.dart';

/// Bootstrap full ICE agent (§6).
final class IceAgentBootstrapFacade {
  const IceAgentBootstrapFacade();

  IceAgentState createInitialState(IceAgentConfig config) =>
      createAgentInitialState(config);

  IceAgentState beginConnectivityChecks({
    required IceAgentState state,
    required Map<String, List<Candidate>> remoteByStream,
  }) =>
      beginAgentConnectivityChecks(state: state, remoteByStream: remoteByStream);
}

/// ICE restart и regather (§9).
final class IceAgentRestartFacade {
  const IceAgentRestartFacade();

  IceAgentRestartResult perform({
    required IceAgentState state,
    IceAgentRestartOptions options = const IceAgentRestartOptions(),
  }) =>
      performAgentRestart(state: state, options: options);

  Future<IceAgentState> regatherCandidates({
    required IceAgentState state,
    required FullGatherInput input,
  }) =>
      regatherFullCandidates(state: state, input: input);

  IceAgentState regatherLiteCandidates({
    required IceAgentState state,
    required LiteGatherInput input,
  }) =>
      regatherLiteCandidatesAfterRestart(state: state, input: input);

  Future<IceAgentRestartResult> restartAndRegather({
    required IceAgentState state,
    IceAgentRestartOptions options = const IceAgentRestartOptions(),
    required FullGatherInput gatherInput,
  }) =>
      restartAndRegatherFull(
        state: state,
        options: options,
        gatherInput: gatherInput,
      );
}

/// Binding response client-side (§7.2.5).
final class IceAgentBindingFacade {
  const IceAgentBindingFacade();

  IceAgentState applyBindingResponse({
    required IceAgentState state,
    required IceAgentBindingResponseInput input,
  }) =>
      applyAgentBindingResponse(state: state, input: input);

  IceAgentState applyBindingTimeout({
    required IceAgentState state,
    required PendingConnectivityCheck pending,
  }) =>
      applyAgentBindingTimeout(state: state, pending: pending);

  CorrelatedBindingResponseInput? correlateBindingResponse(
    BindingCorrelationRequest request,
  ) =>
      correlateAgentBindingResponse(request);

  IceAgentState applyCorrelatedBindingResponse({
    required IceAgentState state,
    required CorrelatedBindingResponseInput input,
    ConnectivityRtoTracker? rtoTracker,
  }) =>
      applyAgentCorrelatedBindingResponse(
        state: state,
        input: input,
        rtoTracker: rtoTracker,
      );

  IceAgentState applyBindingIcmpFailure(AgentBindingIcmpFailureInput input) =>
      applyAgentBindingIcmpFailure(input);
}

/// Incoming Binding request server-side (§7.3).
final class IceAgentIncomingBindingFacade {
  const IceAgentIncomingBindingFacade();

  IceAgentIncomingBindingResult? handleIncomingBinding({
    required IceAgentState state,
    required IncomingBindingContext context,
    ConnectivityChecker? checker,
    BindingResponseDscpProvider? dscpForResponse,
  }) =>
      handleAgentIncomingBinding(
        state: state,
        context: context,
        checker: checker,
        dscpForResponse: dscpForResponse,
      );
}

/// Scheduled checks и Ta/RTO (§6.1.4, §14).
final class IceAgentSchedulingFacade {
  const IceAgentSchedulingFacade();

  ScheduledCheck? pickNextConnectivityCheck({required IceAgentState state}) =>
      pickAgentConnectivityCheck(state: state);

  IceAgentState markConnectivityCheckInProgress({
    required IceAgentState state,
    required ScheduledCheck scheduled,
  }) =>
      markAgentCheckInProgress(state: state, scheduled: scheduled);

  Future<IceAgentCheckOutcome?> runInitialConnectivityCheck(
    AgentConnectivityCheckInput input,
  ) =>
      runAgentInitialConnectivityCheckWithSync(input);

  Future<IceAgentTaTickResult> runTaConnectivityCheck(
    AgentConnectivityCheckInput input,
  ) =>
      runAgentTaConnectivityCheck(input);

  IceAgentState applyRtoTimeouts({
    required IceAgentState state,
    required ConnectivityRtoTracker rtoTracker,
    required DateTime now,
    ConnectivityChecker? checker,
  }) =>
      applyAgentRtoTimeouts(
        state: state,
        rtoTracker: rtoTracker,
        now: now,
        inFlight: checker?.inFlight,
      );
}

/// Data transport path (§12).
final class IceAgentTransportFacade {
  const IceAgentTransportFacade();

  DataSendPath? resolveDataSendPath({
    required IceAgentState state,
    required String streamId,
    required int componentId,
    Set<String> iceOptions = const {},
  }) =>
      resolveAgentDataSendPath(
        state: state,
        streamId: streamId,
        componentId: componentId,
        iceOptions: iceOptions,
      );
}

/// Session lifecycle: checklist sync, keepalives (§6.1.3, §11).
final class IceAgentLifecycleFacade {
  const IceAgentLifecycleFacade();

  IceAgentState onChecklistStateChanged({
    required IceAgentState state,
    required ChecklistSet checklistSet,
  }) =>
      onAgentChecklistStateChanged(state: state, checklistSet: checklistSet);

  KeepaliveTickResult tickKeepalives({
    required IceAgentState state,
    required KeepaliveManager manager,
    required DateTime now,
  }) =>
      tickAgentKeepalives(manager: manager, state: state, now: now);
}
