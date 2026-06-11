import 'dart:typed_data';

import 'package:ice/src/agent/agent_binding_outcome.dart';
import 'package:ice/src/agent/agent_state_copy.dart';
import 'package:ice/src/agent/ice_agent_state.dart';
import 'package:ice/src/agent/ice_agent_state_access.dart';
import 'package:ice/src/agent/ice_session_state_machine.dart';
import 'package:ice/src/checklist/pair_state_machine.dart';
import 'package:ice/src/connectivity/check_scheduler.dart';
import 'package:ice/src/connectivity/connectivity_rto_tracker.dart';
import 'package:ice/src/connectivity/icmp_failure.dart';
import 'package:ice/src/connectivity/in_flight_check_registry.dart';
import 'package:ice/src/connectivity/pending_check_correlation.dart';
import 'package:ice/src/connectivity/pending_connectivity_check.dart';
import 'package:ice/src/connectivity/response_handler.dart';
import 'package:ice/src/connectivity/scheduled_check.dart';
import 'package:ice/src/types/transport_address.dart';

export 'package:ice/src/agent/agent_binding_outcome.dart';
export 'package:ice/src/agent/agent_incoming_binding.dart';

/// Вход ICMP failure на connectivity check (§7.2.5.2.2).
final class AgentBindingIcmpFailureInput {
  const AgentBindingIcmpFailureInput({
    required this.state,
    required this.pending,
    required this.icmp,
    this.rtoTracker,
    this.inFlight,
    this.processIcmpErrors = true,
  });

  final IceAgentState state;
  final PendingConnectivityCheck pending;
  final ConnectivityIcmpError icmp;
  final ConnectivityRtoTracker? rtoTracker;
  final InFlightCheckRegistry? inFlight;
  final bool processIcmpErrors;
}

/// Вход для обработки Binding response через [IceAgent].
///
/// RFC 8445
/// [§7.2.5](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5).
final class IceAgentBindingResponseInput {
  const IceAgentBindingResponseInput({
    required this.pending,
    required this.responsePacket,
    required this.responseSource,
    required this.responseDestination,
    this.remotePassword,
  });

  final PendingConnectivityCheck pending;
  final Uint8List responsePacket;
  final TransportAddress responseSource;
  final TransportAddress responseDestination;
  final String? remotePassword;
}

/// Выбирает следующий scheduled connectivity check (§6.1.4.2).
///
/// RFC 8445
/// [§6.1.4.2](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.4.2).
/// Tests: `test/spec/rfc_ice_agent_connectivity_test.dart`.
ScheduledCheck? pickAgentConnectivityCheck({required IceAgentState state}) {
  final scheduler = state.schedulerState;
  final initial = pickInitialScheduledCheck(
    state: scheduler,
    localRole: state.localRole,
  );
  if (initial != null) {
    return initial;
  }
  return pickNextScheduledCheck(state: scheduler, localRole: state.localRole);
}

/// Переводит пару в In-Progress перед отправкой check (§6.1.4.2).
///
/// RFC 8445
/// [§6.1.4.2](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.4.2).
/// Tests: `test/spec/rfc_ice_agent_connectivity_test.dart`.
IceAgentState markAgentCheckInProgress({
  required IceAgentState state,
  required ScheduledCheck scheduled,
}) {
  final updatedSet = markPairInProgress(
    set: state.checklistSet,
    streamId: scheduled.streamId,
    target: scheduled.pair,
  );
  final scheduler = state.schedulerState..set = updatedSet;
  return copyAgentState(
    state,
    AgentStateCopy(
      lists: AgentListsCopy(
        checklistSet: updatedSet,
        schedulerState: scheduler,
      ),
      session: AgentSessionCopy(
        sessionState: computeIceSessionState(updatedSet),
      ),
    ),
  );
}

/// Обрабатывает Binding response и обновляет agent state (§7.2.5).
///
/// RFC 8445
/// [§7.2.5](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5).
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
IceAgentState applyAgentBindingResponse({
  required IceAgentState state,
  required IceAgentBindingResponseInput input,
}) {
  final outcome = handleBindingResponse(
    BindingResponseContext(
      pending: input.pending,
      checklistSet: state.checklistSet,
      validListSet: state.validListSet,
      localCandidates: state.localCandidates,
      localRole: state.localRole,
      responsePacket: input.responsePacket,
      responseSource: input.responseSource,
      responseDestination: input.responseDestination,
      remotePassword: input.remotePassword,
    ),
  );
  return applyBindingOutcomeToAgent(state: state, outcome: outcome);
}

/// Коррелирует STUN response с pending check через RTO tracker (§7.2.5 R1).
///
/// RFC 8445
/// [§7.2.5](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5).
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
CorrelatedBindingResponseInput? correlateAgentBindingResponse(
  BindingCorrelationRequest request,
) => correlateBindingResponse(request);

/// Обрабатывает correlated Binding response (§7.2.5).
///
/// RFC 8445
/// [§7.2.5](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5).
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
IceAgentState applyAgentCorrelatedBindingResponse({
  required IceAgentState state,
  required CorrelatedBindingResponseInput input,
  ConnectivityRtoTracker? rtoTracker,
  InFlightCheckRegistry? inFlight,
}) {
  final next = applyAgentBindingResponse(
    state: state,
    input: IceAgentBindingResponseInput(
      pending: input.pending,
      responsePacket: input.responsePacket,
      responseSource: input.responseSource,
      responseDestination: input.responseDestination,
      remotePassword: input.remotePassword,
    ),
  );
  rtoTracker?.remove(input.pending);
  inFlight?.clear(input.pending);
  return next;
}

/// Обрабатывает hard ICMP error (§7.2.5.2.2).
///
/// RFC 8445
/// [§7.2.5.2.2](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.2.2).
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
IceAgentState applyAgentBindingIcmpFailure(AgentBindingIcmpFailureInput input) {
  final outcome = handleBindingIcmpFailure(
    BindingIcmpFailureContext(
      pending: input.pending,
      checklistSet: input.state.checklistSet,
      validListSet: input.state.validListSet,
      icmp: input.icmp,
      processIcmpErrors: input.processIcmpErrors,
    ),
  );
  input.rtoTracker?.remove(input.pending);
  input.inFlight?.clear(input.pending);
  return applyBindingOutcomeToAgent(state: input.state, outcome: outcome);
}

/// Обрабатывает timeout connectivity check (§7.2.5.2.3).
///
/// RFC 8445
/// [§7.2.5.2.3](https://datatracker.ietf.org/doc/html/rfc8445#section-7.2.5.2.3).
/// Tests: `test/spec/rfc_7_2_5_response_test.dart`.
IceAgentState applyAgentBindingTimeout({
  required IceAgentState state,
  required PendingConnectivityCheck pending,
}) {
  final outcome = handleBindingTimeout(
    pending: pending,
    checklistSet: state.checklistSet,
    validListSet: state.validListSet,
  );
  return applyBindingOutcomeToAgent(state: state, outcome: outcome);
}
